import 'package:collection/collection.dart';

const _deepEquality = DeepCollectionEquality();

/// Compares two objects without an identity by their [values]. Two objects of
/// different types are never equal.
mixin ValueEquality {
  /// Every field of the object, lists and maps included.
  List<Object?> get values;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ValueEquality &&
          other.runtimeType == runtimeType &&
          _deepEquality.equals(values, other.values));

  @override
  int get hashCode => Object.hash(runtimeType, _deepEquality.hash(values));
}
