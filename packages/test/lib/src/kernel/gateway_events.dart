// ignore: implementation_imports
import 'package:mineral/src/domains/events/event.dart';

final class GatewayEvents {
  static const _guildOnly = <String, Event>{
    'GUILD_CREATE': Event.guildCreate,
    'GUILD_UPDATE': Event.guildUpdate,
    'GUILD_DELETE': Event.guildDelete,
    'GUILD_MEMBER_ADD': Event.guildMemberAdd,
    'GUILD_MEMBER_REMOVE': Event.guildMemberRemove,
    'GUILD_MEMBER_UPDATE': Event.guildMemberUpdate,
    'GUILD_BAN_ADD': Event.guildBanAdd,
    'GUILD_BAN_REMOVE': Event.guildBanRemove,
    'GUILD_ROLE_CREATE': Event.guildRoleCreate,
    'GUILD_ROLE_UPDATE': Event.guildRoleUpdate,
    'GUILD_ROLE_DELETE': Event.guildRoleDelete,
    'GUILD_EMOJIS_UPDATE': Event.guildEmojisUpdate,
    'GUILD_STICKERS_UPDATE': Event.guildStickersUpdate,
    'PRESENCE_UPDATE': Event.guildPresenceUpdate,
    'VOICE_STATE_UPDATE': Event.voiceStateUpdate,
    'INVITE_CREATE': Event.inviteCreate,
    'INVITE_DELETE': Event.inviteDelete,
    'THREAD_CREATE': Event.guildThreadCreate,
    'THREAD_UPDATE': Event.guildThreadUpdate,
    'THREAD_DELETE': Event.guildThreadDelete,
  };

  static const _byScope = <String, (Event, Event)>{
    'MESSAGE_CREATE': (Event.guildMessageCreate, Event.privateMessageCreate),
    'MESSAGE_UPDATE': (Event.guildMessageUpdate, Event.privateMessageUpdate),
    'MESSAGE_DELETE': (Event.guildMessageDelete, Event.privateMessageDelete),
    'MESSAGE_REACTION_ADD': (
      Event.guildMessageReactionAdd,
      Event.privateMessageReactionAdd,
    ),
    'MESSAGE_REACTION_REMOVE': (
      Event.guildMessageReactionRemove,
      Event.privateMessageReactionRemove,
    ),
  };

  GatewayEvents._();

  static Event? of(String type, Map<String, dynamic> payload) {
    final scoped = _byScope[type];
    if (scoped == null) {
      return _guildOnly[type];
    }

    return payload['guild_id'] == null ? scoped.$2 : scoped.$1;
  }
}
