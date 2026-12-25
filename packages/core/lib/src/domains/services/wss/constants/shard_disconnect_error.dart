enum DisconnectAction { resume, reconnect, fatal }

enum ShardDisconnectError {
  // Closes the session on Discord's side -> reconnect
  normal(1000, 'Normal', DisconnectAction.reconnect),

  // Standard WebSocket close codes -> resume
  goingAway(1001, 'Going away', DisconnectAction.resume),
  disconnect(1002, 'Disconnect', DisconnectAction.resume),
  invalidData(1003, 'Invalid contracts', DisconnectAction.resume),
  noStatusReceived(1005, 'No status received', DisconnectAction.resume),
  abnormalClosure(1006, 'Abnormal closure', DisconnectAction.resume),
  policyViolation(1008, 'Policy violation', DisconnectAction.resume),
  tooBig(1009, 'Message too big', DisconnectAction.resume),
  extensionRequired(1010, 'Extension required', DisconnectAction.resume),
  unexpectedCondition(1011, 'Unexpected condition', DisconnectAction.resume),
  serviceRestart(1012, 'Service restart', DisconnectAction.resume),
  tryAgainLater(1013, 'Try again later', DisconnectAction.resume),
  invalidTls(1015, 'Invalid TLS', DisconnectAction.resume),

  // Discord codes -> resume, unless a new session is required
  unknownError(4000, 'Unknown error', DisconnectAction.resume),
  unknownOpCode(4001, 'Unknown opcode', DisconnectAction.resume),
  decodeError(4002, 'Decode error', DisconnectAction.resume),
  notAuthenticated(4003, 'Not authenticated', DisconnectAction.resume),
  alreadyAuthenticated(
    4005,
    'Already authenticated',
    DisconnectAction.reconnect,
  ),
  invalidSequence(4007, 'Invalid sequence', DisconnectAction.reconnect),
  rateLimited(4008, 'Rate limited', DisconnectAction.resume),
  sessionTimeout(4009, 'Session timed out', DisconnectAction.reconnect),

  // Discord fatal codes -> fatal
  authenticationFailed(4004, 'Authentication failed', DisconnectAction.fatal),
  invalidShard(4010, 'Invalid shard', DisconnectAction.fatal),
  shardingRequired(4011, 'Sharding required', DisconnectAction.fatal),
  invalidApiVersion(4012, 'Invalid API version', DisconnectAction.fatal),
  invalidIntents(4013, 'Invalid intent(s)', DisconnectAction.fatal),
  disallowedIntents(4014, 'Disallowed intent(s)', DisconnectAction.fatal);

  final int code;
  final String message;
  final DisconnectAction action;

  const ShardDisconnectError(this.code, this.message, this.action);
}
