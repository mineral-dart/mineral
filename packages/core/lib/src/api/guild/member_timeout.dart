final class MemberTimeout {
  DateTime? duration;
  bool get isTimeout => duration?.isAfter(DateTime.now()) ?? false;

  MemberTimeout({required this.duration});
}
