import 'package:mineral/api.dart';

final class CreatorMonetizationRequestCreatedAuditLog extends AuditLog {
  final String requestId;

  CreatorMonetizationRequestCreatedAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.requestId,
  }) : super(AuditLogType.creatorMonetizationRequestCreated, guildId, userId);
}

final class CreatorMonetizationTermsAcceptedAuditLog extends AuditLog {
  final String termsId;

  CreatorMonetizationTermsAcceptedAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.termsId,
  }) : super(AuditLogType.creatorMonetizationTermsAccepted, guildId, userId);
}

final class OnboardingPromptCreateAuditLog extends AuditLog {
  final Snowflake promptId;
  final String promptTitle;

  OnboardingPromptCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.promptId,
    required this.promptTitle,
  }) : super(AuditLogType.onboardingPromptCreate, guildId, userId);
}

final class OnboardingPromptUpdateAuditLog extends AuditLog {
  final Snowflake promptId;
  final List<Change> changes;

  OnboardingPromptUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.promptId,
    required this.changes,
  }) : super(AuditLogType.onboardingPromptUpdate, guildId, userId);
}

final class OnboardingPromptDeleteAuditLog extends AuditLog {
  final Snowflake promptId;
  final String promptTitle;

  OnboardingPromptDeleteAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.promptId,
    required this.promptTitle,
  }) : super(AuditLogType.onboardingPromptDelete, guildId, userId);
}

final class OnboardingCreateAuditLog extends AuditLog {
  final List<Change> changes;

  OnboardingCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.changes,
  }) : super(AuditLogType.onboardingCreate, guildId, userId);
}

final class OnboardingUpdateAuditLog extends AuditLog {
  final List<Change> changes;

  OnboardingUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.changes,
  }) : super(AuditLogType.onboardingUpdate, guildId, userId);
}

final class HomeSettingsCreateAuditLog extends AuditLog {
  final List<Change> changes;

  HomeSettingsCreateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.changes,
  }) : super(AuditLogType.homeSettingsCreate, guildId, userId);
}

final class HomeSettingsUpdateAuditLog extends AuditLog {
  final List<Change> changes;

  HomeSettingsUpdateAuditLog({
    required Snowflake guildId,
    required Snowflake userId,
    required super.ctx,
    required this.changes,
  }) : super(AuditLogType.homeSettingsUpdate, guildId, userId);
}
