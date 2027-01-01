import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/services.dart';
import 'package:mineral/src/domains/services/wss/constants/op_code.dart';
import 'package:mineral/src/domains/services/wss/running_strategy.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_server.dart';
import 'package:mineral/src/infrastructure/internals/http_interactions/interaction_signature.dart';
import 'package:mineral/src/infrastructure/internals/packets/packet_type.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mineral/src/infrastructure/internals/wss/websocket_isolate_message_transfert.dart';
import 'package:mineral/src/infrastructure/services/wss/websocket_message.dart';

/// Where the bot listens for the interactions of Discord.
typedef InteractionAddress = ({Object host, int port});

/// Replaces the gateway: the only events are the interactions that Discord
/// sends over HTTP.
///
/// See `docs/specs/http-interactions.md`.
final class InteractionEndpoint extends WebsocketOrchestratorContract {
  static const _guildsPerPage = 200;

  final InteractionAddress _address;
  final HttpClientContract _httpClient;
  final LoggerContract _logger;

  InteractionServer? _server;

  bool _isClosed = false;

  @override
  final ShardingConfigContract config;

  /// Set by the composition root, which builds the command manager after the
  /// endpoint.
  late final Future<void> Function(Snowflake applicationId, Snowflake guildId)
  registerGuildCommands;

  InteractionEndpoint(
    this.config, {
    required InteractionAddress address,
    required HttpClientContract httpClient,
    required LoggerContract logger,
  }) : _address = address,
       _httpClient = httpClient,
       _logger = logger;

  /// The port in use, once [createShards] is done.
  int get port => _server!.port;

  @override
  Future<void> createShards(RunningStrategy strategy) async {
    final user = await _get<Map<String, dynamic>>('/users/@me');
    final application = await _get<Map<String, dynamic>>('/applications/@me');
    final guilds = await _guilds();
    if (_isClosed) {
      return;
    }

    final server = _server = InteractionServer(
      signature: InteractionSignature(application['verify_key'] as String),
      onInteraction: (payload) =>
          _dispatch(strategy, PacketType.interactionCreate, payload),
      logger: _logger,
    );
    await server.open(_address.host, _address.port);
    _logger.info('Waiting for interactions on port ${server.port}');

    _dispatch(strategy, PacketType.ready, {
      'v': config.version,
      'user': {
        ...user,
        'mfa_enabled': user['mfa_enabled'] ?? false,
        'flags': user['flags'] ?? 0,
      },
      'application': {...application, 'flags': application['flags'] ?? 0},
      'session_type': 'http',
      'private_channels': const <dynamic>[],
      'presences': const <dynamic>[],
      'guilds': guilds,
    });

    final applicationId = Snowflake.parse(application['id']);
    for (final guild in guilds) {
      final guildId = Snowflake.parse((guild as Map<String, dynamic>)['id']);
      unawaited(registerGuildCommands(applicationId, guildId));
    }
  }

  Future<void> close() async {
    _isClosed = true;
    await _server?.close();
  }

  void _dispatch(
    RunningStrategy strategy,
    PacketType type,
    Map<String, dynamic> payload,
  ) {
    strategy.dispatch(
      WebsocketMessageImpl(
        channelName: 'http',
        originalContent: payload,
        content: ShardMessage<Map<String, dynamic>>(
          type: type.name,
          opCode: OpCode.dispatch,
          sequence: null,
          payload: payload,
        ),
      ),
    );
  }

  Future<List<dynamic>> _guilds() async {
    final guilds = <dynamic>[];
    while (true) {
      final page = await _get<List<dynamic>>('/users/@me/guilds', {
        'limit': '$_guildsPerPage',
        if (guilds.isNotEmpty)
          'after': (guilds.last as Map<String, dynamic>)['id'] as String,
      });
      guilds.addAll(page);
      if (page.length < _guildsPerPage) {
        return guilds;
      }
    }
  }

  Future<T> _get<T>(String path, [Map<String, String>? query]) async {
    final response = await _httpClient.get<T>(
      Request.json(endpoint: path, queryParameters: query),
    );
    return switch (response.statusCode) {
      final int code when _httpClient.status.isSuccess(code) => response.body,
      401 => throw TokenException('This token is invalid or expired'),
      final int code => throw HttpStatusException(code, response.bodyString),
    };
  }

  Never _needsGateway(String what) => throw StateError(
    '$what needs the gateway, and this bot receives its interactions over '
    'HTTP.',
  );

  @override
  Map<int, ShardContract> get shards => const {};

  @override
  Future<void> Function()? onFatalDisconnect;

  @override
  List<RequestQueueEntry> get requestQueue => const [];

  @override
  void addToRequestQueue(RequestQueueEntry entry) =>
      _needsGateway('This request');

  @override
  RequestQueueEntry? findInRequestQueue(String uid) => null;

  @override
  void removeFromRequestQueue(RequestQueueEntry entry) {}

  @override
  void send(WebsocketIsolateMessageTransfert message) =>
      _needsGateway('This request');

  @override
  void setBotPresence(
    List<BotActivity>? activity,
    StatusType? status,
    bool? afk,
  ) => _needsGateway('The presence of the bot');

  @override
  Future<Presence> getMemberPresence(String guildId, String id) async =>
      _needsGateway('The presence of a member');

  @override
  void requestChannelInfo(
    String guildId, {
    List<String> fields = const ['status', 'voice_start_time'],
  }) => _needsGateway('The status of the voice channels');

  @override
  Future<Map<String, dynamic>> getWebsocketEndpoint() async =>
      _needsGateway('This request');
}
