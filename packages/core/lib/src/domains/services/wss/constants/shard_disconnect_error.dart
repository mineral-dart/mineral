enum DisconnectAction { resume, reconnect, fatal }

enum ShardDisconnectError(
  final int code,
  final String message,
  final DisconnectAction action,
) {
  // Closes the session on Discord's side -> reconnect
  normal(1000, 'Normal', .reconnect),

  // Standard WebSocket close codes -> resume
  goingAway(1001, 'Going away', .resume),
  disconnect(1002, 'Disconnect', .resume),
  invalidData(1003, 'Invalid contracts', .resume),
  noStatusReceived(1005, 'No status received', .resume),
  abnormalClosure(1006, 'Abnormal closure', .resume),
  policyViolation(1008, 'Policy violation', .resume),
  tooBig(1009, 'Message too big', .resume),
  extensionRequired(1010, 'Extension required', .resume),
  unexpectedCondition(1011, 'Unexpected condition', .resume),
  serviceRestart(1012, 'Service restart', .resume),
  tryAgainLater(1013, 'Try again later', .resume),
  invalidTls(1015, 'Invalid TLS', .resume),

  // Discord codes -> resume, unless a new session is required
  unknownError(4000, 'Unknown error', .resume),
  unknownOpCode(4001, 'Unknown opcode', .resume),
  decodeError(4002, 'Decode error', .resume),
  notAuthenticated(4003, 'Not authenticated', .resume),
  alreadyAuthenticated(4005, 'Already authenticated', .reconnect),
  invalidSequence(4007, 'Invalid sequence', .reconnect),
  rateLimited(4008, 'Rate limited', .resume),
  sessionTimeout(4009, 'Session timed out', .reconnect),

  // Discord fatal codes -> fatal
  authenticationFailed(4004, 'Authentication failed', .fatal),
  invalidShard(4010, 'Invalid shard', .fatal),
  shardingRequired(4011, 'Sharding required', .fatal),
  invalidApiVersion(4012, 'Invalid API version', .fatal),
  invalidIntents(4013, 'Invalid intent(s)', .fatal),
  disallowedIntents(4014, 'Disallowed intent(s)', .fatal),
}
