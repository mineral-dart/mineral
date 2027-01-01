import 'package:mineral/api.dart';

final class CreatorMonetizationRequestCreatedAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String requestId,
}) extends AuditLog {
  this : super(AuditLogType.creatorMonetizationRequestCreated, guildId, userId);
}

final class CreatorMonetizationTermsAcceptedAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final String termsId,
}) extends AuditLog {
  this : super(AuditLogType.creatorMonetizationTermsAccepted, guildId, userId);
}

final class OnboardingPromptCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake promptId,
  required final String promptTitle,
}) extends AuditLog {
  this : super(AuditLogType.onboardingPromptCreate, guildId, userId);
}

final class OnboardingPromptUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake promptId,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.onboardingPromptUpdate, guildId, userId);
}

final class OnboardingPromptDeleteAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final Snowflake promptId,
  required final String promptTitle,
}) extends AuditLog {
  this : super(AuditLogType.onboardingPromptDelete, guildId, userId);
}

final class OnboardingCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.onboardingCreate, guildId, userId);
}

final class OnboardingUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.onboardingUpdate, guildId, userId);
}

final class HomeSettingsCreateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.homeSettingsCreate, guildId, userId);
}

final class HomeSettingsUpdateAuditLog({
  required Snowflake guildId,
  required Snowflake userId,
  required super.ctx,
  required final List<Change> changes,
}) extends AuditLog {
  this : super(AuditLogType.homeSettingsUpdate, guildId, userId);
}
