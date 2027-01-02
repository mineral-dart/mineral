import 'dart:io';

import 'package:test/test.dart';

const _exempt = {
  'BaseMessage': 'interface, implemented by Message',
  'GuildMessage': 'interface, implemented by Message',
  'PrivateMessage': 'interface, implemented by Message',
  'Attachment': 'value of a message',
  'AttachmentUpdate': 'value sent to Discord',
  'ChannelProperties': 'data of a channel',
  'MessageProperties': 'data of a message',
  'ChannelMethods': 'methods of a channel',
  'ChannelPermissionOverwrite': 'value of a channel',
  'PartialApplication': 'value of the bot',
  'SelectMenu': 'component',
  'SelectMenuOption': 'component',
  'IntegrationAccount': 'value of an integration',
  'IntegrationApplication': 'value of an integration',
  'ApplicationCommandPermission': 'value of a command',
  'GuildApplicationCommandPermissions': 'value of a command',
  'OnboardingPromptOption': 'value of the onboarding',
  'OnboardingPrompt': 'value of the onboarding',
  'Onboarding': 'value of a guild',
  'GuildScheduledEventUser': 'value of an event',
  'TemplateManager': 'manager',
};

final _declaration = RegExp(
  r'^(?:abstract |final |base |sealed |interface )*(?:class|mixin)(?: const)? (\w+)',
  multiLine: true,
);
final _hasId = RegExp(
  r'Snowflake\??\s+(?:get\s+)?(?:id|soundId)\b|String\s+code\b',
);

final _inherits = RegExp(r'extends (?:Channel|GuildChannel|PartialEmoji)\b');

const _leftOutTypes = {
  'EntityContext': 'service handle, it holds no data',
  'WebsocketOrchestratorContract': 'service handle, it holds no data',
  'MemberManager': 'manager of the guild, it holds only the guild id',
  'RoleManager': 'manager of the guild, it holds only the guild id',
  'GuildThreadManager': 'manager of the guild, it holds only the guild id',
  'RulesManager': 'manager of the guild, it holds only the guild id',
  'EmojiManager': 'manager of the guild, it holds only the guild id',
  'StickerManager': 'manager of the guild, it holds only the guild id',
  'ThreadsManager': 'manager of the channel, it holds only ids',
  'ChannelMethods': 'methods of the channel, they hold no data',
  'MessageManager': 'manager of the channel, it holds only ids',
  'ReactionManager': 'reactions of a message, left out of its values',
};

const _leftOutFields = {
  'Message.components': 'parsed from the raw components, which are compared',
  'User.presence': 'live state of the user, it changes without an update',
  'Member.permissions': 'only sent with an interaction, not part of the member',
};

final _valuesGetter = RegExp(r'List<Object\?> get values\s*=>([^;]*);');

List<String> _split(String params) {
  final parts = <String>[];
  final current = StringBuffer();
  var depth = 0;
  for (final char in params.split('')) {
    if ('([<'.contains(char)) {
      depth++;
    } else if (')]>'.contains(char)) {
      depth--;
    }
    if (char == ',' && depth == 0) {
      parts.add(current.toString());
      current.clear();
    } else if (depth > 0 || !'{}'.contains(char)) {
      current.write(char);
    }
  }
  parts.add(current.toString());
  return parts
      .map((part) => part.trim())
      .where((part) => part.isNotEmpty)
      .toList();
}

String? _parameters(String chunk, String name) {
  final start = RegExp('class (?:const )?$name\\b(?:<[^>]*>)?(?:\\.\\w+)?\\(');
  final match = start.firstMatch(chunk);
  if (match == null) {
    return null;
  }
  var depth = 0;
  for (var i = match.end - 1; i < chunk.length; i++) {
    if (chunk[i] == '(') {
      depth++;
    } else if (chunk[i] == ')' && --depth == 0) {
      return chunk.substring(match.end, i);
    }
  }
  return null;
}

String _base(String type) => type
    .replaceAll(RegExp(r'@override|required|final|var'), '')
    .trim()
    .split('<')
    .first
    .replaceAll('?', '');

final class _Field(final String name, final String type, final bool overrides);

List<_Field> _fields(String chunk, String name) {
  final fields = <_Field>[
    for (final match in RegExp(
      r'^  (?:late )?final ([\w<>?, ]+) (\w+)(?: =|;)',
      multiLine: true,
    ).allMatches(chunk))
      _Field(match.group(2)!, match.group(1)!, false),
  ];

  final parameters = _parameters(chunk, name);
  if (parameters == null) {
    return fields;
  }
  for (final parameter in _split(parameters)) {
    final declaration = parameter.split(RegExp(r'\s=\s')).first;
    final match = RegExp(
      r'^(.*)\s+(\w+)$',
      dotAll: true,
    ).firstMatch(declaration);
    if (match == null || !RegExp(r'\b(?:final|var)\b').hasMatch(declaration)) {
      continue;
    }
    fields.add(
      _Field(
        match.group(2)!,
        match.group(1)!,
        declaration.contains('@override'),
      ),
    );
  }
  return fields;
}

void main() {
  test('every entity names the fields it holds in its values', () {
    final missing = <String>[];

    for (final file in Directory(
      'lib/src/api',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) {
        continue;
      }
      final source = file.readAsStringSync();
      final matches = _declaration.allMatches(source).toList();
      for (var i = 0; i < matches.length; i++) {
        final name = matches[i].group(1)!;
        final end = i + 1 < matches.length
            ? matches[i + 1].start
            : source.length;
        final chunk = source.substring(matches[i].start, end);
        final getter = _valuesGetter.firstMatch(chunk);
        final equal = RegExp(r'with (?:EntityEquality|ValueEquality)\b');

        if (getter == null) {
          if (equal.hasMatch(chunk) && !chunk.startsWith('abstract')) {
            missing.add('$name has no `values` in ${file.path}');
          }
          continue;
        }

        final values = getter.group(1)!.replaceAll('...', ' ');
        final delegates = values.contains('super.values');
        for (final field in _fields(chunk, name)) {
          final named = RegExp('(?<![\\w.\$])${RegExp.escape(field.name)}\\b')
              .hasMatch(values);
          if (named ||
              (delegates && field.overrides) ||
              _leftOutTypes.containsKey(_base(field.type)) ||
              _leftOutFields.containsKey('$name.${field.name}')) {
            continue;
          }
          missing.add('$name.${field.name} in ${file.path}');
        }
      }
    }

    expect(
      missing,
      isEmpty,
      reason: 'Name the field in `values`, or leave it out in this test.',
    );
  });

  test('every entity with an id compares by it', () {
    final missing = <String>[];

    for (final file in Directory(
      'lib/src/api',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) {
        continue;
      }
      final source = file.readAsStringSync();
      final matches = _declaration.allMatches(source).toList();
      for (var i = 0; i < matches.length; i++) {
        final name = matches[i].group(1)!;
        final end = i + 1 < matches.length
            ? matches[i + 1].start
            : source.length;
        final chunk = source.substring(matches[i].start, end);
        final declaresId = _hasId.hasMatch(chunk);
        if (declaresId &&
            !_exempt.containsKey(name) &&
            !chunk.contains('with EntityEquality') &&
            !chunk.contains(_inherits)) {
          missing.add('$name in ${file.path}');
        }
      }
    }

    expect(
      missing,
      isEmpty,
      reason: 'Add `with EntityEquality` and an `identity`, or exempt it here.',
    );
  });
}
