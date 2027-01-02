/// What the member submitted in a modal, by the custom id of each field.
///
/// ```dart
/// final subject = values.require<String>('subject');
/// final urgent = values.get<bool>('urgent') ?? false;
/// final reviewers = values.list<Member>('reviewers');
/// ```
final class const ModalValues(final Map<String, dynamic> _values) {
  /// The value of [name], `null` when the member chose nothing or when the
  /// modal has no such field.
  ///
  /// Throws an [ArgumentError] when the value is not a [T].
  T? get<T>(String name) =>
      _values[name] == null ? null : _typed<T>(name, _values[name]);

  /// The value of [name], or an [ArgumentError] when there is none.
  T require<T>(String name) {
    if (_values[name] == null) {
      throw ArgumentError.value(name, 'name', 'This field has no value');
    }
    return _typed<T>(name, _values[name]);
  }

  /// The choices of a select menu, a checkbox group or a file upload, empty when
  /// there is none.
  List<T> list<T>(String name) => [
    for (final value in get<List<dynamic>>(name) ?? const [])
      _typed<T>(name, value),
  ];

  bool has(String name) => _values.containsKey(name);

  Map<String, dynamic> toMap() => Map.unmodifiable(_values);

  T _typed<T>(String name, Object? value) => value is T
      ? value
      : throw ArgumentError.value(
          value,
          name,
          'Expected a $T but the field holds a ${value.runtimeType}',
        );

  @override
  String toString() => 'ModalValues($_values)';
}
