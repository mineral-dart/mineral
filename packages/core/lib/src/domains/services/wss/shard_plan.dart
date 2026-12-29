/// The shards of this process among all the shards of the bot.
final class ShardPlan {
  final int total;

  /// In ascending order, without duplicates.
  final List<int> ids;

  ShardPlan({required this.total, required Iterable<int> ids})
    : ids = List.unmodifiable(ids.toSet().toList()..sort()) {
    if (total < 1) {
      throw ArgumentError.value(total, 'total', 'must be at least 1');
    }
    if (this.ids.isEmpty) {
      throw ArgumentError.value(ids, 'ids', 'must not be empty');
    }
    if (this.ids.first < 0 || this.ids.last >= total) {
      throw ArgumentError.value(ids, 'ids', 'must be between 0 and $total - 1');
    }
  }

  /// Whether this process does what must happen once for the whole bot.
  bool get isPrimary => ids.first == 0;

  bool get isSplit => ids.length < total;

  bool owns(int shard) => ids.contains(shard % total);
}
