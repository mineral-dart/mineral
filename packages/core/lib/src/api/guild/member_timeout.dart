final class MemberTimeout({required var DateTime? duration}) {
  bool get isTimeout => duration?.isAfter(DateTime.now()) ?? false;
}
