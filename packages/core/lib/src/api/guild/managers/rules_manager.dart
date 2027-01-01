import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/utils/not_found.dart';

final class RulesManager {
  final EntityContext _ctx;
  DataStoreContract get _datastore => _ctx.datastore;

  final Snowflake _guildId;

  RulesManager(this._guildId, {required EntityContext ctx}) : _ctx = ctx;

  /// Fetch the guild's auto moderation rules.
  /// ```dart
  /// final rules = await guild.settings.rulesManager.fetch();
  /// ```
  Future<Map<Snowflake, AutoModerationRule>> fetch({
    @Deprecated('It has no effect: fetch always asks Discord.')
    bool force = false,
  }) => _datastore.rules.fetch(_guildId.value, force);

  /// Get an auto moderation rule by its id, or `null` when it does not exist.
  /// ```dart
  /// final rule = await guild.settings.rulesManager.get('1091121140090535956');
  /// ```
  Future<AutoModerationRule?> get(String id, {bool force = false}) =>
      _datastore.rules.get(_guildId.value, id, force).nullIfNotFound();

  /// Create an auto moderation rule.
  /// ```dart
  /// final rule = await guild.settings.rulesManager.create(
  ///   guildId: guild.id,
  ///   name: 'No spam',
  ///   eventType: AutoModerationEventType.messageSend,
  ///   triggerType: TriggerType.spam,
  ///   actions: [],
  /// );
  /// ```
  Future<AutoModerationRule> create({
    required Object guildId,
    required String name,
    required AutoModerationEventType eventType,
    required TriggerType triggerType,
    required List<Action> actions,
    TriggerMetadata? triggerMetadata,
    List<Snowflake> exemptRoles = const [],
    List<Snowflake> exemptChannels = const [],
    bool enabled = true,
    String? reason,
  }) => _datastore.rules.create(
    guildId: guildId,
    name: name,
    eventType: eventType,
    triggerType: triggerType,
    actions: actions,
    triggerMetadata: triggerMetadata,
    exemptRoles: exemptRoles,
    exemptChannels: exemptChannels,
    enabled: enabled,
    reason: reason,
  );
}
