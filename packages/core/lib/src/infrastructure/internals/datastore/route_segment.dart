final _digits = RegExp(r'^\d+$');

/// Path segment holding a Discord id.
///
/// Throws an [ArgumentError] when [id] is not made of digits, so a value
/// containing a `/` cannot reach another route.
String idSegment(Object? id) {
  final value = id.toString();
  if (!_digits.hasMatch(value)) {
    throw ArgumentError.value(id, 'id', 'A Discord id is made of digits');
  }
  return value;
}

/// Path segment holding a code or a token, percent-encoded.
///
/// Throws an [ArgumentError] on an empty value, `.` and `..`, which would
/// change the route even when encoded.
String textSegment(String value) {
  if (value.isEmpty || value == '.' || value == '..') {
    throw ArgumentError.value(value, 'value', 'Not a valid code');
  }
  return Uri.encodeComponent(value);
}
