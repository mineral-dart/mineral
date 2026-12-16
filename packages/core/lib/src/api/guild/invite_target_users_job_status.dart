/// State of an asynchronous invite target users job.
enum InviteTargetUsersJobState {
  unspecified(0),
  processing(1),
  completed(2),
  failed(3);

  final int value;

  const InviteTargetUsersJobState(this.value);

  factory InviteTargetUsersJobState.of(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => InviteTargetUsersJobState.unspecified,
    );
  }
}

/// Progress of the job processing the target users CSV of an invite.
final class InviteTargetUsersJobStatus {
  final InviteTargetUsersJobState status;
  final int totalUsers;
  final int processedUsers;
  final DateTime? createdAt;
  final DateTime? completedAt;

  /// Why the job failed, set when [status] is failed.
  final String? errorMessage;

  InviteTargetUsersJobStatus({
    required this.status,
    required this.totalUsers,
    required this.processedUsers,
    this.createdAt,
    this.completedAt,
    this.errorMessage,
  });
}
