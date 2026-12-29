import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef GatewayFrame = ({int connection, String path, int op, dynamic data});

final class GatewayConnection {
  final int number;
  final WebSocket _webSocket;
  final Socket _socket;

  bool _isClosed = false;

  GatewayConnection._(this.number, this._webSocket, this._socket);

  /// Does nothing once [close] was called: a frame of the client can still
  /// arrive during the closing handshake.
  void send(int op, {dynamic data, int? sequence, String? type}) {
    if (_isClosed) {
      return;
    }
    _webSocket.add(jsonEncode({'op': op, 'd': data, 's': sequence, 't': type}));
  }

  Future<void> close([int? code]) {
    _isClosed = true;
    return _webSocket.close(code);
  }

  void drop() => _socket.destroy();
}

/// A local Discord gateway that answers IDENTIFY with READY and RESUME with
/// RESUMED, and records every frame except heartbeats.
final class FakeGateway {
  final _RecordingServerSocket _sockets;
  final HttpServer _server;
  final List<GatewayConnection> connections = [];
  final List<String> paths = [];
  final List<GatewayFrame> frames = [];

  /// When each shard identified, by index.
  final Map<int, List<Duration>> identifies = {};
  final Stopwatch _clock = Stopwatch()..start();

  /// Added to the data of READY.
  Map<String, dynamic> readyData = const {};

  Duration heartbeatInterval = const Duration(minutes: 1);
  bool acknowledgesHeartbeats = true;

  /// The resume url sent in READY. Defaults to `<url>/resume`.
  String? resumeUrl;

  /// Called for each new connection. Returning `true` skips HELLO.
  bool Function(GatewayConnection connection)? onConnect;

  /// Called for each RESUME. Returning `true` skips RESUMED.
  bool Function(GatewayConnection connection)? onResume;

  FakeGateway._(this._sockets) : _server = HttpServer.listenOn(_sockets) {
    _server.listen(_accept);
  }

  static Future<FakeGateway> start() async => FakeGateway._(
    _RecordingServerSocket(
      await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
    ),
  );

  String get url => 'ws://127.0.0.1:${_sockets.port}/main';

  Future<void> stop() async {
    for (final connection in connections) {
      connection.drop();
    }
    await _server.close(force: true);
    await _sockets.close();
  }

  Future<void> _accept(HttpRequest request) async {
    final path = request.uri.path;
    final socket = _sockets.accepted[request.connectionInfo!.remotePort]!;
    final webSocket = await WebSocketTransformer.upgrade(request);
    final connection = GatewayConnection._(
      connections.length + 1,
      webSocket,
      socket,
    );
    connections.add(connection);
    paths.add(path);
    webSocket.listen(
      (message) => _receive(connection, path, message as String),
      onError: (_) {},
    );

    if (onConnect?.call(connection) ?? false) {
      return;
    }
    connection.send(
      10,
      data: {'heartbeat_interval': heartbeatInterval.inMilliseconds},
    );
  }

  void _receive(GatewayConnection connection, String path, String message) {
    final json = jsonDecode(message) as Map<String, dynamic>;
    final op = json['op'] as int;
    if (op == 1) {
      if (acknowledgesHeartbeats) {
        connection.send(11);
      }
      return;
    }

    frames.add((
      connection: connection.number,
      path: path,
      op: op,
      data: json['d'],
    ));
    if (op == 2) {
      if (json['d'] case {'shard': [final int shard, _]}) {
        identifies.putIfAbsent(shard, () => []).add(_clock.elapsed);
      }
      connection.send(
        0,
        type: 'READY',
        sequence: 1,
        data: {
          ...readyData,
          'session_id': 'session-${connection.number}',
          'resume_gateway_url':
              resumeUrl ?? 'ws://127.0.0.1:${_sockets.port}/resume',
        },
      );
    }
    if (op == 6 && !(onResume?.call(connection) ?? false)) {
      connection.send(0, type: 'RESUMED', sequence: 3, data: {});
    }
  }
}

final class _RecordingServerSocket extends StreamView<Socket>
    implements ServerSocket {
  final ServerSocket _inner;
  final Map<int, Socket> accepted;

  _RecordingServerSocket._(this._inner, this.accepted, super.stream);

  factory _RecordingServerSocket(ServerSocket inner) {
    final accepted = <int, Socket>{};
    return _RecordingServerSocket._(
      inner,
      accepted,
      inner.map((socket) {
        accepted[socket.remotePort] = socket;
        return socket;
      }),
    );
  }

  @override
  InternetAddress get address => _inner.address;

  @override
  int get port => _inner.port;

  @override
  Future<ServerSocket> close() => _inner.close();
}
