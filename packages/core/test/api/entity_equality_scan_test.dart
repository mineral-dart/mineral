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

void main() {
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
