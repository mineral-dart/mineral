/// A change to the exclusion of a member, given to `MemberBuilder`.
///
/// ```dart
/// await member.edit(
///   MemberBuilder(exclude: Exclusion.set(duration: Duration(hours: 1))),
/// );
///
/// await member.edit(MemberBuilder(exclude: Exclusion.remove));
/// ```
sealed class Exclusion {
  const Exclusion();

  /// Excludes the member for [duration], up to 28 days.
  const factory Exclusion.set({required Duration duration}) = ExclusionSet;

  /// Ends the exclusion of the member.
  static const Exclusion remove = ExclusionRemove();
}

final class ExclusionSet extends Exclusion {
  final Duration duration;

  const ExclusionSet({required this.duration});
}

final class ExclusionRemove extends Exclusion {
  const ExclusionRemove();
}
