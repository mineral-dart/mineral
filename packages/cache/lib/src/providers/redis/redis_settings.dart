/// The connection settings of a `RedisProvider`.
final class RedisSettings {
  final String host;
  final int port;

  /// Whether a password was given. The password itself is not kept in the settings.
  final bool hasPassword;

  /// Whether the connection uses TLS.
  final bool tls;

  /// The index of the database.
  final int db;

  /// The start of every key.
  final String keyPrefix;

  RedisSettings(
    this.host,
    this.port, {
    this.hasPassword = false,
    this.tls = false,
    this.db = 0,
    this.keyPrefix = 'mineral:',
  });
}
