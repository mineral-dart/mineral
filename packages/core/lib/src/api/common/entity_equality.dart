/// Compares two objects of the same entity by their [identity], whatever their
/// other fields. Two objects of different types are never equal.
mixin EntityEquality {
  /// What tells an entity from another of the same type, usually its id.
  Object get identity;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntityEquality &&
          other.runtimeType == runtimeType &&
          other.identity == identity);

  @override
  int get hashCode => Object.hash(runtimeType, identity);
}
