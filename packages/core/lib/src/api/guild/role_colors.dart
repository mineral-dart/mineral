import 'package:mineral/src/api/common/color.dart';

/// The colors of a role: a solid color, a two-color gradient or a holographic style.
final class RoleColors {
  /// The primary color of the role.
  final Color primary;

  /// The secondary color, turning the role into a gradient.
  final Color? secondary;

  /// The tertiary color, turning the gradient into a holographic style.
  final Color? tertiary;

  RoleColors({required this.primary, this.secondary, this.tertiary});

  /// Whether the role is displayed as a gradient.
  bool get isGradient => secondary != null;

  /// Whether the role is displayed with the holographic style.
  bool get isHolographic => tertiary != null;

  factory RoleColors.fromJson(Map<String, dynamic> json) {
    final secondary = json['secondary_color'] as int?;
    final tertiary = json['tertiary_color'] as int?;

    return RoleColors(
      primary: Color.of(json['primary_color'] as int? ?? 0),
      secondary: secondary == null ? null : Color.of(secondary),
      tertiary: tertiary == null ? null : Color.of(tertiary),
    );
  }

  Map<String, dynamic> toJson() => {
    'primary_color': primary.toInt(),
    'secondary_color': secondary?.toInt(),
    'tertiary_color': tertiary?.toInt(),
  };
}
