final class RedisSettings {
  final String host;
  final int port;
  final bool hasPassword;
  final bool tls;
  final int db;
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
