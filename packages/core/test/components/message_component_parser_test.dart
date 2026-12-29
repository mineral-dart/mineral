import 'package:mineral/api.dart';
import 'package:mineral/src/api/common/components/message_component_parser.dart';
import 'package:test/test.dart';

MessageComponent _parse(Map<String, dynamic> json) =>
    MessageComponentParser.parse(json);

Map<String, dynamic> _media(String url) => {
  'url': url,
  'proxy_url': 'https://media.discordapp.net/$url',
  'height': 100,
  'width': 200,
  'content_type': 'image/png',
  'placeholder': 'abc',
  'placeholder_version': 1,
  'flags': 0,
};

void main() {
  group('MessageComponentParser', () {
    test('text display', () {
      final c = _parse({'type': 10, 'id': 1, 'content': 'hello'});

      expect((c as TextDisplay).content, 'hello');
    });

    test('separator defaults to a small divider', () {
      final c = _parse({'type': 14, 'id': 1}) as Separator;

      expect(c.divider, isTrue);
      expect(c.spacing, SeparatorSize.small);
    });

    test('separator reads divider and large spacing', () {
      final c = _parse({'type': 14, 'id': 1, 'divider': false, 'spacing': 2});

      expect((c as Separator).divider, isFalse);
      expect(c.spacing, SeparatorSize.large);
    });

    test('container without accent color or spoiler', () {
      final c = _parse({
        'type': 17,
        'id': 1,
        'components': [
          {'type': 10, 'id': 2, 'content': 'inside'},
        ],
      });

      expect((c as Container).color, isNull);
      expect(c.spoiler, isFalse);
      expect((c.components.single as TextDisplay).content, 'inside');
    });

    test('container with a null accent color and a spoiler', () {
      final c = _parse({
        'type': 17,
        'id': 1,
        'accent_color': null,
        'spoiler': true,
        'components': <dynamic>[],
      });

      expect((c as Container).color, isNull);
      expect(c.spoiler, isTrue);
      expect(
        (_parse({'type': 17, 'accent_color': 0x00ff00}) as Container).color
            .toString(),
        '#00ff00',
      );
      expect(c.components, isEmpty);
    });

    test('section with a thumbnail accessory', () {
      final c = _parse({
        'type': 9,
        'id': 1,
        'components': [
          {'type': 10, 'id': 2, 'content': 'title'},
          {'type': 10, 'id': 3, 'content': 'body'},
        ],
        'accessory': {
          'type': 11,
          'id': 4,
          'media': _media('https://cdn.discordapp.com/a.png'),
          'description': 'alt',
          'spoiler': true,
        },
      });

      final section = c as Section;
      expect(section.components.map((e) => (e as TextDisplay).content), [
        'title',
        'body',
      ]);
      expect(section.button, isNull);
      final media = section.thumbnail!.media;
      expect(media.url, 'https://cdn.discordapp.com/a.png');
      expect(
        media.proxyUrl,
        'https://media.discordapp.net/https://cdn.discordapp.com/a.png',
      );
      expect(media.height, 100);
      expect(media.width, 200);
      expect(media.contentType, 'image/png');
      expect(media.description, 'alt');
      expect(media.spoiler, isTrue);
    });

    test('section with a button accessory', () {
      final c = _parse({
        'type': 9,
        'id': 1,
        'components': [
          {'type': 10, 'id': 2, 'content': 'title'},
        ],
        'accessory': {
          'type': 2,
          'id': 3,
          'style': 5,
          'label': 'Docs',
          'url': 'https://mineral.dev',
        },
      });

      final button = (c as Section).button!;
      expect(c.thumbnail, isNull);
      expect(button.style, ButtonType.link);
      expect(button.url, 'https://mineral.dev');
      expect(button.customId, isNull);
    });

    test('section with an unsupported accessory is unknown', () {
      final raw = {
        'type': 9,
        'id': 1,
        'components': <dynamic>[],
        'accessory': {'type': 10, 'content': 'nope'},
      };

      final c = _parse(raw);

      expect(c, isA<UnknownComponent>());
      expect(c.toJson(), raw);
    });

    test('button with emoji, disabled and premium sku', () {
      final row = _parse({
        'type': 1,
        'id': 1,
        'components': [
          {
            'type': 2,
            'id': 2,
            'style': 3,
            'custom_id': 'ok',
            'disabled': true,
            'emoji': {'id': '123', 'name': 'yes', 'animated': true},
          },
          {
            'type': 2,
            'id': 3,
            'style': 4,
            'custom_id': 'no',
            'emoji': {'id': null, 'name': '🔥'},
          },
          {'type': 2, 'id': 4, 'style': 6, 'sku_id': '999'},
        ],
      });

      final [ok, no, premium] = (row as ActionRow).components.cast<Button>();
      expect(ok.style, ButtonType.success);
      expect(ok.disabled, isTrue);
      expect(ok.emoji?.id, Snowflake('123'));
      expect(ok.emoji?.name, 'yes');
      expect(ok.emoji?.animated, isTrue);
      expect(no.style, ButtonType.danger);
      expect(no.disabled, isFalse);
      expect(no.emoji?.id, isNull);
      expect(no.emoji?.name, '🔥');
      expect(no.emoji?.animated, isFalse);
      expect(premium.style, ButtonType.premium);
      expect(premium.skuId, '999');
    });

    test('button with an unknown style is unknown and re-sent as is', () {
      final raw = {
        'type': 2,
        'id': 1,
        'style': 7,
        'custom_id': 'x',
        'label': 'L',
      };

      final c = _parse(raw);

      expect(c, isA<UnknownComponent>());
      expect(MessageBuilder.fromComponents([c]).build().single, raw);
    });

    test('thumbnail reads its size, an unknown one is unknown', () {
      final raw = {
        'type': 11,
        'id': 1,
        'media': _media('https://cdn.discordapp.com/a.png'),
        'size': 4,
      };

      expect((_parse(raw) as Thumbnail).size, ThumbnailSize.small);
      expect(
        (_parse({...raw}..remove('size')) as Thumbnail).size,
        ThumbnailSize.largeResponsive,
      );
      expect(_parse({...raw, 'size': 9}), isA<UnknownComponent>());
    });

    test('collapsible with its content', () {
      final c = _parse({
        'type': 24,
        'id': 1,
        'items': [
          {
            'label': 'Rules',
            'description': null,
            'expanded': true,
            'components': [
              {'type': 10, 'id': 2, 'content': 'Be kind.'},
            ],
          },
          {
            'label': 'Links',
            'description': 'Outside',
            'components': [
              {'type': 14, 'id': 3},
            ],
          },
        ],
      });

      final [rules, links] = (c as Collapsible).items;
      expect(rules.isExpanded, isTrue);
      expect(rules.description, isNull);
      expect((rules.components.single as TextDisplay).content, 'Be kind.');
      expect(links.isExpanded, isFalse);
      expect(links.description, 'Outside');
      expect(links.components.single, isA<Separator>());
    });

    test('overflow menu in a row and as an accessory', () {
      final menu = {
        'type': 25,
        'id': 2,
        'groups': [
          {
            'label': 'Ticket',
            'components': [
              {'type': 26, 'custom_id': 'rename', 'label': 'Rename'},
              {
                'type': 26,
                'custom_id': 'delete',
                'label': 'Delete',
                'style': 2,
                'disabled': true,
                'emoji': {'name': '🗑️'},
              },
            ],
          },
          {
            'components': [
              {
                'type': 26,
                'label': 'Docs',
                'style': 3,
                'url': 'https://mineral-dart.dev',
              },
            ],
          },
        ],
      };

      final row = _parse({
        'type': 1,
        'components': [menu],
      });
      final [ticket, other] =
          ((row as ActionRow).components.single as OverflowMenu).groups;
      final [rename, delete] = ticket.items;
      expect(ticket.label, 'Ticket');
      expect(rename.style, MenuActionStyle.normal);
      expect(rename.customId, 'rename');
      expect(delete.style, MenuActionStyle.danger);
      expect(delete.isDisabled, isTrue);
      expect(delete.emoji!.name, '🗑️');
      expect(other.label, isNull);
      expect(other.items.single.url, 'https://mineral-dart.dev');
      expect(other.items.single.customId, isNull);

      final section = _parse({
        'type': 9,
        'components': [
          {'type': 10, 'content': 'title'},
        ],
        'accessory': menu,
      });
      expect((section as Section).overflowMenu!.groups, hasLength(2));
    });

    test('components that do not fit their class are kept as received', () {
      for (final raw in [
        {'type': 24, 'items': <dynamic>[]},
        {
          'type': 24,
          'items': [
            {'components': <dynamic>[]},
          ],
        },
        {'type': 25, 'groups': <dynamic>[]},
        {
          'type': 25,
          'groups': [
            {
              'components': [
                {
                  'type': 26,
                  'label': 'New style',
                  'style': 7,
                  'custom_id': 'a',
                },
              ],
            },
          ],
        },
        {
          'type': 25,
          'groups': [
            {
              'components': [
                {'type': 26, 'label': 'No id'},
              ],
            },
          ],
        },
      ]) {
        final c = _parse(raw);
        expect(c, isA<UnknownComponent>(), reason: '$raw');
        expect(MessageBuilder.fromComponents([c]).build().single, raw);
      }
    });

    test('channel select menu with an unknown channel type is unknown', () {
      expect(
        _parse({
          'type': 8,
          'id': 1,
          'custom_id': 'c',
          'channel_types': [0, 999],
        }),
        isA<UnknownComponent>(),
      );
    });

    test('text select menu', () {
      final c = _parse({
        'type': 3,
        'id': 1,
        'custom_id': 'color',
        'placeholder': 'Pick one',
        'min_values': 1,
        'max_values': 2,
        'disabled': false,
        'options': [
          {
            'label': 'Red',
            'value': 'red',
            'description': 'warm',
            'emoji': {'name': '🟥'},
            'default': true,
          },
          {'label': 'Blue', 'value': 'blue'},
        ],
      });

      final menu = c as SelectMenu;
      expect(menu.type, ComponentType.textSelectMenu);
      expect(menu.customId, 'color');
      expect(menu.placeholder, 'Pick one');
      expect(menu.minValues, 1);
      expect(menu.maxValues, 2);
      expect(menu.disabled, isFalse);
      final [red, blue] = menu.options;
      expect(red.label, 'Red');
      expect(red.value, 'red');
      expect(red.description, 'warm');
      expect(red.emoji?.name, '🟥');
      expect(red.isDefault, isTrue);
      expect(blue.description, isNull);
      expect(blue.isDefault, isFalse);
    });

    test('channel select menu with types and defaults', () {
      final c = _parse({
        'type': 8,
        'id': 1,
        'custom_id': 'chan',
        'channel_types': [0, 2],
        'default_values': [
          {'id': '555', 'type': 'channel'},
        ],
      });

      final menu = c as SelectMenu;
      expect(menu.type, ComponentType.channelSelectMenu);
      expect(menu.channelTypes, [
        ChannelType.guildText,
        ChannelType.guildVoice,
      ]);
      expect(menu.defaultValues, [Snowflake('555')]);
      expect(menu.toJson()['default_values'], [
        {'id': '555', 'type': 'channel'},
      ]);
    });

    test('user and role select menus', () {
      final user = _parse({'type': 5, 'id': 1, 'custom_id': 'u'});
      final role = _parse({'type': 6, 'id': 2, 'custom_id': 'r'});

      expect((user as SelectMenu).type, ComponentType.userSelectMenu);
      expect((role as SelectMenu).type, ComponentType.roleSelectMenu);
    });

    test('mentionable select menu keeps typed defaults', () {
      final c = _parse({
        'type': 7,
        'id': 1,
        'custom_id': 'm',
        'default_values': [
          {'id': '1', 'type': 'user'},
          {'id': '2', 'type': 'role'},
        ],
      });

      final menu = c as SelectMenu;
      expect(menu.type, ComponentType.mentionableSelectMenu);
      expect(menu.defaultValues, [Snowflake('1'), Snowflake('2')]);
      expect(menu.toJson()['default_values'], [
        {'id': '1', 'type': 'user'},
        {'id': '2', 'type': 'role'},
      ]);
    });

    test('media gallery', () {
      final c = _parse({
        'type': 12,
        'id': 1,
        'items': [
          {'media': _media('https://cdn.discordapp.com/1.png')},
          {
            'media': _media('https://cdn.discordapp.com/2.png'),
            'description': 'second',
            'spoiler': true,
          },
        ],
      });

      final [first, second] = (c as MediaGallery).items;
      expect(first.url, 'https://cdn.discordapp.com/1.png');
      expect(first.description, isNull);
      expect(first.spoiler, isNull);
      expect(second.description, 'second');
      expect(second.spoiler, isTrue);
    });

    test('empty media gallery is unknown', () {
      expect(
        _parse({'type': 12, 'id': 1, 'items': <dynamic>[]}),
        isA<UnknownComponent>(),
      );
    });

    test('media gallery item without a url is unknown', () {
      expect(
        _parse({
          'type': 12,
          'id': 1,
          'items': [
            {'media': <String, dynamic>{}},
          ],
        }),
        isA<UnknownComponent>(),
      );
    });

    test('file reads the file media item and spoiler', () {
      final c = _parse({
        'type': 13,
        'id': 1,
        'file': {
          'url': 'attachment://report.pdf',
          'proxy_url': 'https://media.discordapp.net/report.pdf',
          'content_type': 'application/pdf',
          'attachment_id': '42',
        },
        'spoiler': true,
        'name': 'report.pdf',
        'size': 2048,
      });

      final item = (c as AttachedFile).item;
      expect(item.url, 'attachment://report.pdf');
      expect(item.proxyUrl, 'https://media.discordapp.net/report.pdf');
      expect(item.contentType, 'application/pdf');
      expect(item.spoiler, isTrue);
      expect(item.bytes, isNull);
      expect(c.toJson()['file'], {'url': 'attachment://report.pdf'});
    });

    test('unknown type keeps the payload', () {
      final raw = {
        'type': 99,
        'id': 1,
        'something': [1, 2],
      };

      final c = _parse(raw) as UnknownComponent;

      expect(c.type, 99);
      expect(UnknownComponent({'type': '10'}).type, isNull);
      expect(c.raw, raw);
      expect(c.toJson(), raw);
      expect(() => c.raw['x'] = 1, throwsUnsupportedError);
    });

    test('wrongly typed fields fall back to unknown without throwing', () {
      expect(_parse({'type': 10, 'content': 3}), isA<UnknownComponent>());
      expect(_parse({'type': 2, 'style': '1'}), isA<UnknownComponent>());
      expect(_parse({'type': 3, 'custom_id': 7}), isA<UnknownComponent>());
      expect(_parse({'type': 11, 'media': 'x'}), isA<UnknownComponent>());
      expect(_parse({'type': 13}), isA<UnknownComponent>());
      expect(_parse({'type': '10'}), isA<UnknownComponent>());
      expect(
        _parse({
          'type': 2,
          'style': 1,
          'custom_id': 5,
          'label': false,
          'emoji': 'x',
        }),
        isA<Button>(),
      );
    });

    test('parseAll skips non-map entries and tolerates a missing list', () {
      expect(MessageComponentParser.parseAll(null), isEmpty);
      expect(MessageComponentParser.parseAll('x'), isEmpty);
      expect(
        MessageComponentParser.parseAll([
          1,
          {'type': 10, 'content': 'a'},
        ]).single,
        isA<TextDisplay>(),
      );
    });
  });
}
