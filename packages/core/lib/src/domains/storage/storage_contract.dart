/// Keeps data between two runs of the bot.
///
/// Unlike the cache, nothing stored here expires.
abstract interface class StorageContract {
  Future<void> init();

  Future<Map<String, dynamic>?> read(String key);

  /// Every entry whose key starts with [prefix].
  Future<Map<String, Map<String, dynamic>>> readAll(String prefix);

  Future<void> write(String key, Map<String, dynamic> value);

  Future<void> delete(String key);

  Future<void> deleteAll(String prefix);

  Future<void> dispose();
}
