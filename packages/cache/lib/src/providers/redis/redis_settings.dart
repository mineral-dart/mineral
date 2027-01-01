/// The connection settings of a `RedisProvider`.
final class RedisSettings(
  final String host,
  final int port, {

  /// Whether a password was given. The password itself is not kept in the settings.
  final bool hasPassword = false,

  /// Whether the connection uses TLS.
  final bool tls = false,

  /// The index of the database.
  final int db = 0,

  /// The start of every key.
  final String keyPrefix = 'mineral:',
});
