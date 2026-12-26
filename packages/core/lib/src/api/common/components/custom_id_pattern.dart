import 'package:mineral/src/infrastructure/io/exceptions/invalid_component_exception.dart';

/// A custom id with parameters, such as `ticket:close:{ticketId}`.
///
/// Use [pattern] as the `customId` of an interactive component or of an event,
/// [build] for the id of each button sent, and [parse] in the handler.
///
/// ```dart
/// final closeTicket = CustomIdPattern('ticket:close:{ticketId}');
///
/// Button closeButton(Snowflake ticketId) =>
///     Button.danger(closeTicket.build({'ticketId': ticketId}), label: 'Close');
///
/// final class CloseTicket extends GuildButtonClickEvent {
///   @override
///   String? get customId => closeTicket.pattern;
///
///   @override
///   Future<void> handle(GuildButtonContext ctx) async {
///     final ticketId = closeTicket
///         .parse(ctx.customId)
///         .require<Snowflake>('ticketId');
///   }
/// }
/// ```
///
/// A value holds at least one character and cannot contain `:`, `{` or `}`.
/// Anyone who can see the component can read its custom id: do not put a
/// secret in it.
final class CustomIdPattern {
  static const _maxLength = 100;
  static final _parameter = RegExp(r'\{([a-zA-Z][a-zA-Z0-9_]*)\}');
  static final _value = RegExp(r'^[^:{}]+$');

  final String pattern;

  /// The names of the parameters, in the order of [pattern].
  late final List<String> parameters = List.unmodifiable({
    for (final match in _parameter.allMatches(pattern)) match[1]!,
  });

  late final RegExp _matcher = _compile();

  CustomIdPattern(this.pattern);

  /// Builds a custom id from [values], one for each of the [parameters].
  ///
  /// Throws an [InvalidComponentException] when a value is missing, unknown or
  /// not allowed, or when the id is longer than the 100 characters Discord
  /// accepts.
  String build(Map<String, Object?> values) {
    for (final name in values.keys) {
      if (!parameters.contains(name)) {
        throw InvalidComponentException(
          'Custom id "$pattern" has no parameter "$name"',
        );
      }
    }

    final customId = pattern.replaceAllMapped(_parameter, (match) {
      final name = match[1]!;
      final value = values[name];
      if (value == null) {
        throw InvalidComponentException(
          'Custom id "$pattern" needs a value for "$name"',
        );
      }

      final text = '$value';
      if (!_value.hasMatch(text)) {
        throw InvalidComponentException(
          'Custom id "$pattern": the value "$text" of "$name" must not be '
          'empty nor contain ":", "{" or "}"',
        );
      }
      return text;
    });

    final length = customId.runes.length;
    if (length > _maxLength) {
      throw InvalidComponentException(
        'Custom id "$customId" has $length characters, Discord '
        'accepts $_maxLength',
      );
    }
    return customId;
  }

  /// Whether [customId] is [pattern] itself or was built from it.
  bool matches(String customId) =>
      customId == pattern ||
      (parameters.isNotEmpty && _matcher.hasMatch(customId));

  /// Reads the values of the [parameters] in [customId].
  ///
  /// Throws an [InvalidComponentException] when [customId] was not built from
  /// this pattern.
  CustomIdParams parse(String customId) {
    final match = _matcher.firstMatch(customId);
    if (match == null) {
      throw InvalidComponentException(
        'Custom id "$customId" does not match "$pattern"',
      );
    }

    return CustomIdParams._({
      for (final (index, name) in parameters.indexed) name: match[index + 1]!,
    });
  }

  RegExp _compile() {
    final source = StringBuffer('^');
    final seen = <String>[];
    var end = 0;

    for (final match in _parameter.allMatches(pattern)) {
      source.write(RegExp.escape(pattern.substring(end, match.start)));
      final name = match[1]!;
      if (seen.contains(name)) {
        source.write('(?:\\${seen.indexOf(name) + 1})');
      } else {
        seen.add(name);
        source.write('([^:{}]+)');
      }
      end = match.end;
    }

    source.write('${RegExp.escape(pattern.substring(end))}\$');
    return RegExp('$source');
  }

  @override
  String toString() => pattern;
}

/// The values read from a custom id by [CustomIdPattern.parse].
final class CustomIdParams {
  final Map<String, String> _values;

  const CustomIdParams._(this._values);

  /// The value of [name], as a [String], a `Snowflake`, an [int] or a [bool].
  ///
  /// Throws an [ArgumentError] when the pattern has no such parameter, or when
  /// its value is not a [T].
  T require<T>(String name) {
    final raw = _values[name];
    if (raw == null) {
      throw ArgumentError.value(name, 'name', 'Unknown custom id parameter');
    }

    final Object? value = switch (T) {
      const (int) => int.tryParse(raw),
      const (bool) => bool.tryParse(raw),
      _ => raw,
    };
    if (value is! T) {
      throw ArgumentError.value(
        raw,
        name,
        'Custom id parameter "$name" is not a $T',
      );
    }
    return value;
  }

  @override
  String toString() => 'CustomIdParams($_values)';
}
