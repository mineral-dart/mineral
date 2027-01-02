import '../data_store/seed_store.dart';
import 'bot_actions.dart';
import 'recorded_action.dart';
import 'rest_answer.dart';

const int _unknownGuild = 10004;
const int _unknownRole = 10011;

/// Edition of guilds and roles. The edits stay in the [SeedStore] so later
/// `GET`s see them.
final class GuildRoutes(final BotActions _actions, final SeedStore _data) {
  RestAnswer? answer(
    String method,
    List<String> segments,
    Map<String, dynamic> body,
    String? reason,
  ) {
    return switch ((method, segments)) {
      ('PATCH', ['guilds', final guild]) => _updateGuild(guild, body, reason),
      ('PATCH', ['guilds', final guild, 'roles', final role]) => _updateRole(
        guild,
        role,
        body,
        reason,
      ),
      _ => null,
    };
  }

  RestAnswer _updateGuild(
    String guildId,
    Map<String, dynamic> body,
    String? reason,
  ) {
    if (_data.guild(guildId) == null) {
      return RestAnswer.notFound('Unknown Guild', _unknownGuild);
    }
    _actions.record(
      GuildEdited(guildId: guildId, changes: body, reason: reason),
    );
    return RestAnswer.ok(<String, dynamic>{
      ..._data.guild(guildId)!.toRawJson(),
      'roles': <Map<String, dynamic>>[
        for (final r in _data.rolesOf(guildId)) r.toRawJson(),
      ],
    });
  }

  RestAnswer _updateRole(
    String guildId,
    String roleId,
    Map<String, dynamic> body,
    String? reason,
  ) {
    final role = _data.role(roleId);
    if (role == null || role.guildId != guildId) {
      return RestAnswer.notFound('Unknown Role', _unknownRole);
    }
    _actions.record(
      RoleEdited(
        guildId: guildId,
        roleId: roleId,
        changes: body,
        reason: reason,
      ),
    );
    return RestAnswer.ok(_data.role(roleId)!.toRawJson());
  }
}
