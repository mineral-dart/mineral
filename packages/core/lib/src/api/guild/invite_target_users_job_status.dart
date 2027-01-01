/// State of an asynchronous invite target users job.
enum InviteTargetUsersJobState(final int value) {
  unspecified(0),
  processing(1),
  completed(2),
  failed(3);

  factory of(int value) {
    return values.firstWhere(
      (e) => e.value == value,
      orElse: () => InviteTargetUsersJobState.unspecified,
    );
  }
}

/// Progress of the job processing the target users CSV of an invite.
final class InviteTargetUsersJobStatus({
  required final InviteTargetUsersJobState status,
  required final int totalUsers,
  required final int processedUsers,
  final DateTime? createdAt,
  final DateTime? completedAt,

  /// Why the job failed, set when [status] is failed.
  final String? errorMessage,
});
