import 'package:mineral/src/domains/services/cache/cache_provider_contract.dart';

/// Tells which entries of a collection still exist, without searching the keys
/// of the cache: a search reads all of them in Redis.
extension CacheCollection on CacheProviderContract? {
  /// Records that the collection holds [keys] and nothing else.
  Future<void> putIndex(String index, Iterable<String> keys) async {
    final cache = this;
    if (cache == null || !cache.config.invalidationEnabled) {
      return;
    }
    await cache.put(index, {'keys': keys.toList()});
  }

  /// The entry of [key], or `null` when [index] says that it was deleted.
  Future<Map<String, dynamic>?> getIndexed(String index, String key) async {
    final entries = await this?.getMany([key, index]);
    return switch (entries) {
      [_, {'keys': final List<dynamic> keys}] when !keys.contains(key) => null,
      [final entry, _] => entry,
      _ => null,
    };
  }
}
