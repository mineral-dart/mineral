import 'package:mineral/api.dart';

/// A component Mineral cannot represent, kept as the payload Discord sent.
///
/// Returned for component types Mineral does not know yet, and for payloads
/// that do not fit the matching component class.
final class UnknownComponent implements MessageComponent {
  final Map<String, dynamic> _raw;

  UnknownComponent(Map<String, dynamic> raw) : _raw = Map.unmodifiable(raw);

  /// The payload as Discord sent it.
  Map<String, dynamic> get raw => _raw;

  /// The raw `type` of the component.
  int? get type => switch (_raw['type']) {
    final int type => type,
    _ => null,
  };

  @override
  Map<String, dynamic> toJson() => Map.of(_raw);
}
