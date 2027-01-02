import 'package:mineral/api.dart' show Choice;
import 'package:mineral/services.dart';

import '../data_store/seed_store.dart';
import '../kernel/pending_tracker.dart';
import '../simulators/interaction_payloads.dart';
import 'bot_actions.dart';
import 'channel_routes.dart';
import 'guild_routes.dart';
import 'moderation_routes.dart';
import 'recorded_action.dart';
import 'rest_answer.dart';

const int _updateMessageCallback = 7;
const int _autocompleteCallback = 8;

/// In-memory [HttpClientContract] that records every outgoing request and
/// translates the well-known Discord REST routes into [RecordedAction]s.
///
/// `GET` requests for guilds, members, roles, channels and users are answered
/// from [SeedStore]; an unknown id yields a 404
/// like Discord does. Any other route that does not match a known pattern
/// becomes a 200/empty response so that handlers proceed without crashing —
/// failing fast on novel routes would leak Discord's REST surface into user
/// tests.
final class RecordingHttpClient(
  final BotActions _actions,
  final PendingTracker _tracker,
  final SeedStore _data,
) implements HttpClientContract {
  final HttpClientConfig _config = HttpClientConfigImpl(
    uri: Uri.parse('https://discord.com/api/v10'),
  );
  final Map<String, ({String id, bool ephemeral})> _callbacks = {};
  final ModerationRoutes _moderation = ModerationRoutes(_actions, _data);
  final ChannelRoutes _channels = ChannelRoutes(_actions, _data);
  final GuildRoutes _guilds = GuildRoutes(_actions, _data);
  int _autoId = 1000;

  @override
  HttpClientStatus get status => HttpClientStatusImpl();

  @override
  HttpInterceptor get interceptor => HttpInterceptorImpl();

  @override
  HttpClientConfig get config => _config;

  @override
  Future<Response<T>> get<T>(RequestContract r) => _handle<T>('GET', r);

  @override
  Future<Response<T>> post<T>(RequestContract r) => _handle<T>('POST', r);

  @override
  Future<Response<T>> put<T>(RequestContract r) => _handle<T>('PUT', r);

  @override
  Future<Response<T>> patch<T>(RequestContract r) => _handle<T>('PATCH', r);

  @override
  Future<Response<T>> delete<T>(RequestContract r) => _handle<T>('DELETE', r);

  @override
  Future<Response<T>> send<T>(RequestContract r) =>
      _handle<T>(r.method ?? 'SEND', r);

  Future<Response<T>> _handle<T>(String method, RequestContract r) {
    final future = _process<T>(method, r);
    _tracker.track(future);
    return future;
  }

  Future<Response<T>> _process<T>(String method, RequestContract r) async {
    final segments = r.url.pathSegments;
    final body = r.body;
    final reason = _readAuditReason(r);

    final routed = _route(method, segments, body, reason);
    if (routed != null) {
      return routed.toResponse<T>(method, r.url);
    }

    if (method == 'GET') {
      final seeded = _answerGet(segments);
      if (seeded != null) {
        return seeded.toResponse<T>(method, r.url);
      }
    }

    if (segments case ['guilds', final guildId, 'members', final memberId]
        when method == 'PATCH' && memberId != '@me') {
      return _editMember(
        guildId,
        memberId,
        body,
        reason,
      ).toResponse<T>(method, r.url);
    }

    return RestAnswer.ok(_interpret(method, segments, body, reason))
        .toResponse<T>(method, r.url);
  }

  RestAnswer? _route(
    String method,
    List<String> segments,
    Object? body,
    String? reason,
  ) {
    final map = body is Map<String, dynamic> ? body : const <String, dynamic>{};
    return _moderation.answer(method, segments, map, reason) ??
        _channels.answer(method, segments, map, reason) ??
        _guilds.answer(method, segments, map, reason);
  }

  RestAnswer _editMember(
    String guildId,
    String memberId,
    Object? body,
    String? reason,
  ) {
    if (_data.member(guildId, memberId) == null) {
      return RestAnswer.notFound('Unknown Member', 10007);
    }
    _actions.record(
      MemberEdited(
        guildId: guildId,
        memberId: memberId,
        changes: body is Map<String, dynamic> ? body : const {},
        reason: reason,
      ),
    );
    return RestAnswer.ok(_data.member(guildId, memberId)!.toRawJson());
  }

  RestAnswer? _answerGet(List<String> segments) {
    switch (segments) {
      case ['guilds', final guildId]:
        final guild = _data.guild(guildId);
        return guild == null
            ? RestAnswer.notFound('Unknown Guild', 10004)
            : RestAnswer.ok(<String, dynamic>{
                ...guild.toRawJson(),
                'roles': <Map<String, dynamic>>[
                  for (final r in _data.rolesOf(guildId)) r.toRawJson(),
                ],
              });
      case ['guilds', final guildId, 'members', final userId]:
        final member = _data.member(guildId, userId);
        return member == null
            ? RestAnswer.notFound('Unknown Member', 10007)
            : RestAnswer.ok(member.toRawJson());
      case ['guilds', final guildId, 'permissions', 'member', final userId]:
        final guild = _data.guild(guildId);
        final member = _data.member(guildId, userId);
        return guild == null || member == null
            ? RestAnswer.notFound('Unknown Member', 10007)
            : RestAnswer.ok(<String, dynamic>{
                'permissions': '${_data.permissionsOf(guild, member)}',
              });
      case ['guilds', final guildId, 'members']:
        return RestAnswer.ok(<Map<String, dynamic>>[
          for (final m in _data.membersOf(guildId)) m.toRawJson(),
        ]);
      case ['guilds', final guildId, 'roles']:
        return RestAnswer.ok(<Map<String, dynamic>>[
          for (final r in _data.rolesOf(guildId)) r.toRawJson(),
        ]);
      case ['guilds', final guildId, 'roles', final roleId]:
        final role = _data.role(roleId);
        return role == null || role.guildId != guildId
            ? RestAnswer.notFound('Unknown Role', 10011)
            : RestAnswer.ok(role.toRawJson());
      case ['users', final userId] when userId != '@me':
        final user = _data.user(userId);
        return user == null
            ? RestAnswer.notFound('Unknown User', 10013)
            : RestAnswer.ok(user.toRawJson());
      default:
        return null;
    }
  }

  Map<String, dynamic> _interpret(
    String method,
    List<String> segments,
    Object? body,
    String? reason,
  ) {
    final map = body is Map<String, dynamic> ? body : const <String, dynamic>{};

    // /interactions/{id}/{token}/callback
    if (segments.length == 4 &&
        segments[0] == 'interactions' &&
        segments[3] == 'callback' &&
        method == 'POST') {
      return _recordInteractionCallback(segments[1], segments[2], map);
    }

    // /webhooks/{applicationId}/{token} — followups, and replies edited on
    // /messages/{id}
    if (segments
        case [
          'webhooks',
          SimulationIds.applicationId,
          final token,
          ...final rest,
        ]
        when method == 'POST' || method == 'PATCH') {
      return _recordInteractionMessage(token, rest.lastOrNull, map);
    }

    // /channels/{channelId}/messages — POST send, edit/delete on /{id}
    if (segments.length >= 3 &&
        segments[0] == 'channels' &&
        segments[2] == 'messages') {
      if (segments.length == 3 && method == 'POST') {
        return _recordChannelSend(segments[1], map);
      }
      if (segments.length == 4) {
        if (method == 'PATCH') {
          _actions.record(
            MessageEdited(
              channelId: segments[1],
              messageId: segments[3],
              content: _extractContent(map['components']),
            ),
          );
        } else if (method == 'DELETE') {
          _actions.record(
            MessageDeleted(channelId: segments[1], messageId: segments[3]),
          );
        }
      }
      return const {};
    }

    // /guilds/{guildId}/bans/{memberId}
    if (segments.length == 4 &&
        segments[0] == 'guilds' &&
        segments[2] == 'bans' &&
        method == 'PUT') {
      final secs = map['delete_message_seconds'];
      _actions.record(
        MemberBanned(
          guildId: segments[1],
          memberId: segments[3],
          reason: reason,
          deleteSince: secs is int ? Duration(seconds: secs) : null,
        ),
      );
      return const {};
    }

    // /guilds/{guildId}/members/{memberId}/roles/{roleId}
    if (segments.length == 6 &&
        segments[0] == 'guilds' &&
        segments[2] == 'members' &&
        segments[4] == 'roles') {
      if (method == 'PUT') {
        _actions.record(
          RoleAssigned(
            guildId: segments[1],
            memberId: segments[3],
            roleId: segments[5],
            reason: reason,
          ),
        );
      } else if (method == 'DELETE') {
        _actions.record(
          RoleRemoved(
            guildId: segments[1],
            memberId: segments[3],
            roleId: segments[5],
            reason: reason,
          ),
        );
      }
      return const {};
    }

    return const {};
  }

  Map<String, dynamic> _recordInteractionCallback(
    String id,
    String token,
    Map<String, dynamic> body,
  ) {
    final type = body['type'];
    final data = body['data'];
    final dataMap = data is Map<String, dynamic>
        ? data
        : const <String, dynamic>{};

    if (type == _autocompleteCallback) {
      _actions.record(
        AutocompleteAnswer(
          interactionId: id,
          token: token,
          choices: [
            for (final choice in dataMap['choices'] as List? ?? const [])
              if (choice case {'name': final String name, 'value': final value})
                Choice<Object?>(name, value),
          ],
        ),
      );
      return const {};
    }

    if (type == 9) {
      _actions.record(
        ModalShown(
          interactionId: id,
          token: token,
          customId: dataMap['custom_id'] as String? ?? '',
          title: dataMap['title'] as String?,
        ),
      );
      return const {};
    }

    final flags = dataMap['flags'];
    final ephemeral = flags is int && (flags & (1 << 6)) != 0;
    final components = _readComponents(dataMap['components']);
    _callbacks[token] = (id: id, ephemeral: ephemeral);

    _actions.record(
      InteractionReply(
        interactionId: id,
        token: token,
        content: _extractContent(dataMap['components']),
        ephemeral: ephemeral,
        components: components,
        isUpdate: type == _updateMessageCallback,
      ),
    );
    return const {};
  }

  Map<String, dynamic> _recordInteractionMessage(
    String token,
    String? messageId,
    Map<String, dynamic> body,
  ) {
    final callback = _callbacks[token];
    final flags = body['flags'];
    // Discord fixes the visibility of the original reply when it is created.
    final ephemeral = messageId == '@original' && callback != null
        ? callback.ephemeral
        : flags is int && (flags & (1 << 6)) != 0;

    _actions.record(
      InteractionReply(
        interactionId: callback?.id ?? '',
        token: token,
        content: _extractContent(body['components']),
        ephemeral: ephemeral,
        components: _readComponents(body['components']),
      ),
    );
    return {'id': messageId ?? (_autoId++).toString()};
  }

  Map<String, dynamic> _recordChannelSend(
    String channelId,
    Map<String, dynamic> body,
  ) {
    final components = _readComponents(body['components']);
    _actions.record(
      SentMessage(
        channelId: channelId,
        content: _extractContent(body['components']),
        components: components,
      ),
    );
    final id = (_autoId++).toString();
    return {
      'id': id,
      'channel_id': channelId,
      'content': _extractContent(body['components']) ?? '',
      'author': {
        'id': '0',
        'username': 'mineral_test',
        'discriminator': '0',
        'bot': true,
      },
      'embeds': const [],
      'components': body['components'] ?? const [],
      'timestamp': DateTime.now().toIso8601String(),
    };
  }

  String? _extractContent(Object? components) {
    if (components is! List) {
      return null;
    }
    final buf = StringBuffer();
    _walkText(components, buf);
    return buf.isEmpty ? null : buf.toString();
  }

  void _walkText(List<dynamic> components, StringBuffer buf) {
    for (final raw in components) {
      if (raw is! Map) {
        continue;
      }
      final type = raw['type'];
      if (type == 10 && raw['content'] is String) {
        if (buf.isNotEmpty) {
          buf.write('\n');
        }
        buf.write(raw['content'] as String);
      }
      final nested = raw['components'];
      if (nested is List) {
        _walkText(nested, buf);
      }
      final items = raw['items'];
      if (items is List) {
        _walkText(items, buf);
      }
    }
  }

  List<Map<String, dynamic>> _readComponents(Object? components) {
    if (components is List) {
      return components
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
    }
    return const [];
  }

  String? _readAuditReason(RequestContract r) {
    for (final h in r.headers) {
      if (h.key == 'X-Audit-Log-Reason' && h.value.isNotEmpty) {
        return Uri.decodeComponent(h.value);
      }
    }
    return null;
  }
}
