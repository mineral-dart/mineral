import '../data_store/seed_store.dart';
import '../payloads/test_payloads.dart';
import 'bot_actions.dart';
import 'recorded_action.dart';
import 'rest_answer.dart';

const int _unknownBan = 10026;

/// Kicks, unbans, bulk bans, ban lookups and bulk message deletion.
final class ModerationRoutes {
  final BotActions _actions;
  final SeedStore _data;

  ModerationRoutes(this._actions, this._data);

  RestAnswer? answer(
    String method,
    List<String> segments,
    Map<String, dynamic> body,
    String? reason,
  ) {
    return switch ((method, segments)) {
      ('DELETE', ['guilds', final guild, 'members', final member])
          when member != '@me' =>
        _kick(guild, member, reason),
      ('DELETE', ['guilds', final guild, 'bans', final user]) => _unban(
        guild,
        user,
        reason,
      ),
      ('POST', ['guilds', final guild, 'bulk-ban']) => _bulkBan(
        guild,
        body,
        reason,
      ),
      ('GET', ['guilds', final guild, 'bans']) => _listBans(guild),
      ('GET', ['guilds', final guild, 'bans', final user]) => _getBan(
        guild,
        user,
      ),
      ('POST', ['channels', final channel, 'messages', 'bulk-delete']) =>
        _bulkDelete(channel, body),
      _ => null,
    };
  }

  RestAnswer _kick(String guildId, String memberId, String? reason) {
    _actions.record(
      MemberKicked(guildId: guildId, memberId: memberId, reason: reason),
    );
    return const RestAnswer.ok(<String, dynamic>{});
  }

  RestAnswer _unban(String guildId, String userId, String? reason) {
    _actions.record(
      MemberUnbanned(guildId: guildId, memberId: userId, reason: reason),
    );
    return const RestAnswer.ok(<String, dynamic>{});
  }

  RestAnswer _bulkBan(
    String guildId,
    Map<String, dynamic> body,
    String? reason,
  ) {
    final ids = _strings(body['user_ids']);
    final seconds = body['delete_message_seconds'];
    for (final id in ids) {
      _actions.record(
        MemberBanned(
          guildId: guildId,
          memberId: id,
          reason: reason,
          deleteSince: seconds is int ? Duration(seconds: seconds) : null,
        ),
      );
    }
    return RestAnswer.ok(<String, dynamic>{
      'banned_users': ids,
      'failed_users': <String>[],
    });
  }

  RestAnswer _listBans(String guildId) {
    return RestAnswer.ok(<Map<String, dynamic>>[
      for (final ban in _bansIn(guildId).values) _banJson(ban),
    ]);
  }

  RestAnswer _getBan(String guildId, String userId) {
    final ban = _bansIn(guildId)[userId];
    return ban == null
        ? RestAnswer.notFound('Unknown Ban', _unknownBan)
        : RestAnswer.ok(_banJson(ban));
  }

  RestAnswer _bulkDelete(String channelId, Map<String, dynamic> body) {
    for (final id in _strings(body['messages'])) {
      _actions.record(MessageDeleted(channelId: channelId, messageId: id));
    }
    return const RestAnswer.ok(<String, dynamic>{});
  }

  Map<String, MemberBanned> _bansIn(String guildId) {
    final bans = <String, MemberBanned>{};
    for (final action in _actions.all) {
      switch (action) {
        case MemberBanned() when action.guildId == guildId:
          bans[action.memberId] = action;
        case MemberUnbanned() when action.guildId == guildId:
          bans.remove(action.memberId);
        default:
          break;
      }
    }
    return bans;
  }

  Map<String, dynamic> _banJson(MemberBanned ban) {
    final user =
        _data.user(ban.memberId) ??
        TestUser(
          id: ban.memberId,
          username: ban.memberId,
          discriminator: '0',
          bot: false,
          globalName: null,
        );
    return {'reason': ban.reason, 'user': user.toRawJson()};
  }

  List<String> _strings(Object? raw) =>
      raw is List ? [for (final e in raw) e.toString()] : const [];
}
