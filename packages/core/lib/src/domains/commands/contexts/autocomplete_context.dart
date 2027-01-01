import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

/// Context passed to an autocomplete handler when Discord sends an
/// INTERACTION_CREATE event with type=4 (APPLICATION_COMMAND_AUTOCOMPLETE).
///
/// It exposes the focused option (name + partial value typed by the user),
/// the other option values that the user has already filled in, and who is
/// typing: the [member] and [guildId] in a server, the [user] in a DM.
final class const AutocompleteContext({
  required final EntityContext _ctx,

  /// The name of the focused option (the one triggering autocomplete).
  required final String name,

  /// The partial string value that the user has typed so far.
  ///
  /// For integer/number options Discord still sends the partial input as a
  /// string, so this is always [String].
  required final String value,

  /// All other options that the user has filled in, keyed by option name.
  ///
  /// The focused option itself is NOT included in this map.
  required final Map<String, dynamic> options,

  /// The id of the interaction, `null` only when the payload carries none.
  final Snowflake? interactionId,

  /// The id of the user who is typing, read straight from the payload.
  ///
  /// `null` only when the payload carries no invoker. [member] and [user] are
  /// built from the payload.
  final Snowflake? userId,

  /// The member who is typing, `null` outside a guild.
  final Member? member,

  /// The user who is typing, `null` in a guild (use [member] there).
  final User? user,

  /// The id of the guild the command is being typed in, `null` in a DM.
  final Snowflake? guildId,

  /// The id of the channel the command is being typed in.
  final Snowflake? channelId,

  /// The language of the user's Discord client.
  final Lang? locale,

  /// The preferred language of the guild, `null` in a DM.
  final Lang? guildLocale,
}) {
  /// Reads the guild from the cache, then from Discord. `null` in a DM.
  Future<Guild?> resolveServer({bool force = false}) async => switch (guildId) {
    final id? => await _ctx.datastore.guild.getOrFail(id, force: force),
    null => null,
  };

  /// Reads the channel from the cache, then from Discord.
  Future<T?> resolveChannel<T extends Channel>({bool force = false}) async =>
      switch (channelId) {
        final id? => await _ctx.datastore.channel.get<T>(id, force: force),
        null => null,
      };

  static Future<AutocompleteContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    EntityContext ctx,
    Map<String, dynamic> payload, {
    required String name,
    required String value,
    required Map<String, dynamic> options,
  }) async {
    final interaction = InteractionPayload(marshaller, datastore, payload);
    final details = InteractionDetails(payload);
    final invokerId = interaction.invokerId;
    final rawId = payload['id'];

    final member = await interaction.member;
    final user = details.guildId == null ? await interaction.user : null;

    return AutocompleteContext(
      ctx: ctx,
      name: name,
      value: value,
      options: options,
      interactionId: rawId != null ? Snowflake.parse(rawId) : null,
      userId: invokerId != null ? Snowflake.parse(invokerId) : null,
      member: member,
      user: user,
      guildId: details.guildId,
      channelId: details.channelId,
      locale: details.locale,
      guildLocale: details.guildLocale,
    );
  }
}
