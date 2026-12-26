import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/guild.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/private/user.dart';
import 'package:mineral/src/domains/common/interaction_details.dart';
import 'package:mineral/src/domains/common/interaction_payload.dart';

/// Context passed to an autocomplete handler when Discord sends an
/// INTERACTION_CREATE event with type=4 (APPLICATION_COMMAND_AUTOCOMPLETE).
///
/// It exposes the focused option (name + partial value typed by the user),
/// the other option values that the user has already filled in, and who is
/// typing: the [member] and [guild] in a server, the [user] in a DM.
final class AutocompleteContext {
  /// The name of the focused option (the one triggering autocomplete).
  final String name;

  /// The partial string value that the user has typed so far.
  ///
  /// For integer/number options Discord still sends the partial input as a
  /// string, so this is always [String].
  final String value;

  /// All other options that the user has filled in, keyed by option name.
  ///
  /// The focused option itself is NOT included in this map.
  final Map<String, dynamic> options;

  /// The id of the interaction, `null` only when the payload carries none.
  final Snowflake? interactionId;

  /// The id of the user who is typing, read straight from the payload.
  ///
  /// `null` only when the payload carries no invoker. [member] and [user] are
  /// built from the payload. [guild] comes from the cache, or from a request,
  /// and is `null` when the lookup fails.
  final Snowflake? userId;

  /// The member who is typing, `null` outside a guild.
  final Member? member;

  /// The user who is typing, `null` in a guild (use [member] there).
  final User? user;

  /// The language of the user's Discord client.
  final Lang? locale;

  /// The preferred language of the guild, `null` in a DM.
  final Lang? guildLocale;

  /// The guild the command is being typed in, `null` in a DM.
  final Guild? guild;

  const AutocompleteContext({
    required this.name,
    required this.value,
    required this.options,
    this.interactionId,
    this.userId,
    this.member,
    this.user,
    this.guild,
    this.locale,
    this.guildLocale,
  });

  static Future<AutocompleteContext> fromMap(
    MarshallerContract marshaller,
    DataStoreContract datastore,
    Map<String, dynamic> payload, {
    required String name,
    required String value,
    required Map<String, dynamic> options,
  }) async {
    final logger = marshaller.logger;
    final interaction = InteractionPayload(marshaller, datastore, payload);
    final details = InteractionDetails(payload);
    final guildId = interaction.guildId;
    final invokerId = interaction.invokerId;
    final rawId = payload['id'];

    final (member, user, guild) = await (
      interaction.member,
      guildId == null ? interaction.user : Future<User?>.value(),
      guildId != null
          ? _lookup(
              () => datastore.guild.get(guildId, false),
              logger,
              'guild $guildId',
            )
          : Future<Guild?>.value(),
    ).wait;

    return AutocompleteContext(
      name: name,
      value: value,
      options: options,
      interactionId: rawId != null ? Snowflake.parse(rawId) : null,
      userId: invokerId != null ? Snowflake.parse(invokerId) : null,
      member: member,
      user: user,
      guild: guild,
      locale: details.locale,
      guildLocale: details.guildLocale,
    );
  }

  static Future<T?> _lookup<T>(
    Future<T?> Function() fetch,
    LoggerContract logger,
    String label,
  ) async {
    try {
      return await fetch();
    } on Exception catch (e) {
      logger.warn('Autocomplete could not resolve $label: $e');
      return null;
    }
  }
}
