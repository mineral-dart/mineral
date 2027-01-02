import 'package:collection/collection.dart';

const _deepEquality = DeepCollectionEquality();

bool _sameValues(List<Object?> a, List<Object?> b) =>
    _deepEquality.equals(a, b);

/// Compares two objects of the same entity by their [identity], whatever their
/// other fields. Two objects of different types are never equal.
mixin EntityEquality {
  /// What tells an entity from another of the same type, usually its id.
  Object get identity;

  /// Every field of the entity that is data, compared by [hasSameValues].
  List<Object?> get values;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EntityEquality &&
          other.runtimeType == runtimeType &&
          other.identity == identity);

  @override
  int get hashCode => Object.hash(runtimeType, identity);

  /// Whether [other] is the same entity and all its [values] are equal, for
  /// instance to tell if an update changed something.
  bool hasSameValues(Object? other) =>
      other is EntityEquality &&
      this == other &&
      _sameValues(values, other.values);
}

/// Compares two objects without an identity by their [values]. Two objects of
/// different types are never equal.
mixin ValueEquality {
  /// Every field of the object, compared with the `==` of its items.
  List<Object?> get values;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ValueEquality &&
          other.runtimeType == runtimeType &&
          _sameValues(values, other.values));

  @override
  int get hashCode => Object.hash(runtimeType, _deepEquality.hash(values));
}
