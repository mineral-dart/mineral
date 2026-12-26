import '../payloads/test_payloads.dart';

const int _interactionTypeCommand = 2;
const int _interactionTypeComponent = 3;
const int _interactionTypeModal = 5;
const int _componentTypeActionRow = 1;
const int _componentTypeButton = 2;
const int _componentTypeLabel = 18;
const int _componentTypeTextInput = 4;
const int _contextGuild = 0;
const int _contextBotDm = 1;
const int _optionSubCommand = 1;
const int _optionSubCommandGroup = 2;
const int _messageFlagComponentsV2 = 1 << 15;

final class SimulationIds {
  static const int _base = 1100000000000000000;
  static const String applicationId = '1000000000000000001';

  int _counter = 0;

  String next() => (_base + ++_counter).toString();
}

final class InteractionPayloads {
  final SimulationIds _ids;

  InteractionPayloads(this._ids);

  List<Map<String, dynamic>> _options(Map<String, Object?> options) {
    return [
      for (final entry in options.entries)
        {
          'name': entry.key,
          'type': _optionType(entry.value),
          'value': _optionValue(entry.value),
        },
    ];
  }

  Map<String, dynamic> command({
    required String path,
    required Map<String, Object?> options,
    required TestUser user,
    required TestChannel channel,
    required TestMember? Function(String id) memberOf,
    TestGuild? guild,
    TestMember? member,
  }) {
    final rawOptions = _options(options);
    final resolved = _resolved(options.values, memberOf);
    final segments = path.split('.');
    if (segments.isEmpty ||
        segments.length > 3 ||
        segments.any((s) => s.isEmpty)) {
      throw ArgumentError.value(
        path,
        'name',
        'Expected "command", "command.sub" or "command.group.sub"',
      );
    }

    final nested = switch (segments.length) {
      1 => rawOptions,
      2 => [
        {'name': segments[1], 'type': _optionSubCommand, 'options': rawOptions},
      ],
      _ => [
        {
          'name': segments[1],
          'type': _optionSubCommandGroup,
          'options': [
            {
              'name': segments[2],
              'type': _optionSubCommand,
              'options': rawOptions,
            },
          ],
        },
      ],
    };

    return {
      ..._interaction(
        type: _interactionTypeCommand,
        user: user,
        channel: channel,
        guild: guild,
        member: member,
      ),
      'data': {
        'id': _ids.next(),
        'name': segments.first,
        'type': 1,
        if (nested.isNotEmpty) 'options': nested,
        if (resolved.isNotEmpty) 'resolved': resolved,
      },
    };
  }

  Map<String, dynamic> button({
    required String customId,
    required TestUser user,
    required TestChannel channel,
    TestGuild? guild,
    TestMember? member,
  }) {
    return {
      ..._interaction(
        type: _interactionTypeComponent,
        user: user,
        channel: channel,
        guild: guild,
        member: member,
      ),
      'message': {
        'id': _ids.next(),
        'channel_id': channel.id,
        'type': 0,
        'content': '',
        'flags': _messageFlagComponentsV2,
        'tts': false,
        'pinned': false,
        'mention_everyone': false,
        'mentions': <dynamic>[],
        'mention_roles': <dynamic>[],
        'attachments': <dynamic>[],
        'embeds': <dynamic>[],
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'edited_timestamp': null,
        'author': {
          'id': SimulationIds.applicationId,
          'username': 'mineral_test',
          'discriminator': '0',
          'avatar': null,
          'bot': true,
        },
        'interaction_metadata': {
          'id': _ids.next(),
          'type': _interactionTypeCommand,
          'user': user.toRawJson(),
          'authorizing_integration_owners': <String, dynamic>{},
        },
        'components': [
          {
            'type': _componentTypeActionRow,
            'id': 1,
            'components': [
              {
                'type': _componentTypeButton,
                'id': 2,
                'style': 1,
                'custom_id': customId,
                'label': customId,
              },
            ],
          },
        ],
      },
      'data': {'custom_id': customId, 'component_type': _componentTypeButton},
    };
  }

  Map<String, dynamic> modalSubmit({
    required String customId,
    required Map<String, String> fields,
    required TestUser user,
    required TestChannel channel,
    TestGuild? guild,
    TestMember? member,
  }) {
    var index = 0;
    return {
      ..._interaction(
        type: _interactionTypeModal,
        user: user,
        channel: channel,
        guild: guild,
        member: member,
      ),
      'data': {
        'custom_id': customId,
        'components': [
          for (final entry in fields.entries)
            {
              'type': _componentTypeLabel,
              'id': ++index,
              'component': {
                'type': _componentTypeTextInput,
                'id': ++index,
                'custom_id': entry.key,
                'value': entry.value,
              },
            },
        ],
      },
    };
  }

  Map<String, dynamic> _interaction({
    required int type,
    required TestUser user,
    required TestChannel channel,
    TestGuild? guild,
    TestMember? member,
  }) {
    final isGuild = guild != null;
    return {
      'id': _ids.next(),
      'application_id': SimulationIds.applicationId,
      'type': type,
      'token': 'token-${_ids.next()}',
      'version': 1,
      'channel_id': channel.id,
      'locale': 'en-US',
      'app_permissions': '0',
      'entitlements': <dynamic>[],
      'context': isGuild ? _contextGuild : _contextBotDm,
      if (isGuild) ...{
        'guild_id': guild.id,
        'guild_locale': 'en-US',
        'guild': {'id': guild.id, 'locale': 'en-US', 'features': <dynamic>[]},
        'member': _interactionMember(member, user, guild),
      } else
        'user': user.toRawJson(),
    };
  }

  Map<String, dynamic> _interactionMember(
    TestMember? member,
    TestUser user,
    TestGuild guild,
  ) {
    final raw =
        (member ??
                TestMember(
                  id: user.id,
                  guildId: guild.id,
                  user: user,
                  roles: const [],
                  nickname: null,
                ))
            .toRawJson()
          ..remove('guild_id');
    return {...raw, 'permissions': '0'};
  }

  Map<String, dynamic> _resolved(
    Iterable<Object?> values,
    TestMember? Function(String id) memberOf,
  ) {
    final users = <String, dynamic>{};
    final members = <String, dynamic>{};
    final roles = <String, dynamic>{};
    final channels = <String, dynamic>{};

    for (final value in values) {
      switch (value) {
        case final TestUser user:
          users[user.id] = user.toRawJson();
          if (memberOf(user.id) case final member?) {
            members[user.id] = _partialMember(member);
          }
        case final TestMember member:
          users[member.id] = member.user.toRawJson();
          if (memberOf(member.id) != null) {
            members[member.id] = _partialMember(member);
          }
        case final TestRole role:
          roles[role.id] = role.toRawJson()..remove('guild_id');
        case final TestChannel channel:
          channels[channel.id] = {
            ...channel.toRawJson()..remove('permission_overwrites'),
            'permissions': '0',
            'app_permissions': '0',
          };
        default:
          break;
      }
    }

    return {
      if (users.isNotEmpty) 'users': users,
      if (members.isNotEmpty) 'members': members,
      if (roles.isNotEmpty) 'roles': roles,
      if (channels.isNotEmpty) 'channels': channels,
    };
  }

  Map<String, dynamic> _partialMember(TestMember member) => {
    ...member.toRawJson()
      ..remove('guild_id')
      ..remove('user')
      ..remove('deaf')
      ..remove('mute'),
    'permissions': '0',
  };

  int _optionType(Object? value) => switch (value) {
    String() => 3,
    int() => 4,
    bool() => 5,
    double() => 10,
    TestUser() || TestMember() => 6,
    TestChannel() => 7,
    TestRole() => 8,
    _ => throw ArgumentError.value(
      value,
      'options',
      'Unsupported option value type ${value.runtimeType}',
    ),
  };

  Object _optionValue(Object? value) => switch (value) {
    final TestUser user => user.id,
    final TestMember member => member.id,
    final TestChannel channel => channel.id,
    final TestRole role => role.id,
    _ => value!,
  };
}
