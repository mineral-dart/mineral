import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/utils/attachment.dart';
import 'package:test/test.dart';

MenuActionItem _item(int i) => MenuActionItem('item:$i', label: 'Item $i');

void main() {
  group('Collapsible', () {
    test('serializes its items and leaves the defaults out', () {
      final builder = MessageBuilder()
        ..addCollapsible([
          CollapsibleItem(
            label: 'Rules',
            builder: MessageBuilder.text('Be kind.'),
          ),
          CollapsibleItem(
            label: 'More',
            description: 'Details',
            isExpanded: true,
            builder: MessageBuilder.text('Text'),
          ),
        ]);

      expect(builder.build(), [
        {
          'type': 24,
          'items': [
            {
              'label': 'Rules',
              'components': [
                {'type': 10, 'content': 'Be kind.'},
              ],
            },
            {
              'label': 'More',
              'description': 'Details',
              'expanded': true,
              'components': [
                {'type': 10, 'content': 'Text'},
              ],
            },
          ],
        },
      ]);
    });

    test('takes 1 to 10 items with labels of 1 to 100 characters', () {
      CollapsibleItem item(String label, {String? description}) =>
          CollapsibleItem(
            label: label,
            description: description,
            builder: MessageBuilder.text('t'),
          );

      expect(() => Collapsible([]), throwsArgumentError);
      expect(
        () => Collapsible(List.generate(11, (i) => item('$i'))),
        throwsArgumentError,
      );
      expect(() => item(''), throwsArgumentError);
      expect(() => item('a' * 101), throwsArgumentError);
      expect(() => item('a', description: ''), throwsArgumentError);
    });

    test('refuses an empty item, a container and a nested collapsible', () {
      MessageBuilder message(MessageBuilder content) =>
          MessageBuilder()
            ..addCollapsible([CollapsibleItem(label: 'a', builder: content)]);
      final text = MessageBuilder.text('t');

      expect(message(MessageBuilder()).build, throwsFormatException);
      expect(
        message(MessageBuilder()..addContainer(builder: text)).build,
        throwsFormatException,
      );
      expect(message(message(text)).build, throwsFormatException);
      expect(
        (MessageBuilder()..addContainer(builder: message(text))).build,
        returnsNormally,
      );
    });

    test('sends the files placed inside its items', () {
      final content = MessageBuilder()
        ..addFile(AttachedFile.fromBytes([1, 2, 3], 'log.txt'))
        ..addSection(
          builder: MessageBuilder.text('t'),
          thumbnail: Thumbnail(AttachedFile.fromBytes([4], 'a.png').item),
        );

      final (_, files) = makeAttachmentFromBuilder(
        MessageBuilder()
          ..addCollapsible([CollapsibleItem(label: 'a', builder: content)]),
      );

      expect(files.map((file) => file.filename), ['log.txt', 'a.png']);
    });
  });

  group('OverflowMenu', () {
    test('serializes an action, a dangerous action and a link', () {
      final builder = MessageBuilder()
        ..addOverflowMenu(
          OverflowMenu.groups([
            OverflowMenuGroup([
              MenuActionItem('rename', label: 'Rename', description: 'Title'),
              MenuActionItem.danger(
                'delete',
                label: 'Delete',
                emoji: PartialEmoji.fromUnicode('🗑️'),
                isDisabled: true,
              ),
            ], label: 'Ticket'),
            OverflowMenuGroup([
              MenuActionItem.link('https://mineral-dart.dev', label: 'Docs'),
            ]),
          ]),
        );

      expect(builder.build(), [
        {
          'type': 1,
          'components': [
            {
              'type': 25,
              'groups': [
                {
                  'label': 'Ticket',
                  'components': [
                    {
                      'type': 26,
                      'style': 1,
                      'label': 'Rename',
                      'custom_id': 'rename',
                      'description': 'Title',
                    },
                    {
                      'type': 26,
                      'style': 2,
                      'label': 'Delete',
                      'custom_id': 'delete',
                      'emoji': {'id': null, 'name': '🗑️', 'animated': false},
                      'disabled': true,
                    },
                  ],
                },
                {
                  'components': [
                    {
                      'type': 26,
                      'style': 3,
                      'label': 'Docs',
                      'url': 'https://mineral-dart.dev',
                    },
                  ],
                },
              ],
            },
          ],
        },
      ]);
    });

    test('takes 1 to 8 items, counted over all the groups', () {
      expect(() => OverflowMenu.groups([]), throwsArgumentError);
      expect(() => OverflowMenu([]), throwsArgumentError);
      expect(() => OverflowMenu(List.generate(9, _item)), throwsArgumentError);
      expect(
        () => OverflowMenu.groups([
          OverflowMenuGroup(List.generate(4, _item)),
          OverflowMenuGroup(List.generate(5, _item)),
        ]),
        throwsArgumentError,
      );
      expect(OverflowMenu(List.generate(8, _item)).groups, hasLength(1));
    });

    test('checks the length of the texts', () {
      expect(() => MenuActionItem('', label: 'a'), throwsArgumentError);
      expect(() => MenuActionItem('a' * 101, label: 'a'), throwsArgumentError);
      expect(() => MenuActionItem('a', label: 'a' * 81), throwsArgumentError);
      expect(
        () => MenuActionItem.link('h' * 513, label: 'a'),
        throwsArgumentError,
      );
      expect(
        () => OverflowMenuGroup([_item(1)], label: 'a' * 81),
        throwsArgumentError,
      );
    });

    test('takes one of the 5 places of a row of buttons', () {
      final menu = OverflowMenu([_item(1)]);
      List<Button> buttons(int count) => List.generate(
        count,
        (i) => Button.primary('button:$i', label: 'Button $i'),
      );

      final row = (MessageBuilder()..addButtons(buttons(4), overflowMenu: menu))
          .build()
          .single;
      expect(
        [for (final c in row['components'] as List) (c as Map)['type']],
        [2, 2, 2, 2, 25],
      );
      expect(
        () => MessageBuilder().addButtons(buttons(5), overflowMenu: menu),
        throwsArgumentError,
      );
    });

    test('is the accessory of a section, alone', () {
      final menu = OverflowMenu([_item(1)]);
      final text = MessageBuilder.text('t');

      final section =
          (MessageBuilder()..addSection(builder: text, overflowMenu: menu))
              .build()
              .single;
      expect((section['accessory'] as Map)['type'], 25);
      expect(
        () => MessageBuilder().addSection(
          builder: text,
          overflowMenu: menu,
          button: Button.primary('a', label: 'a'),
        ),
        throwsArgumentError,
      );
    });
  });

  test('ModalBuilder.addColorPicker places the picker in a label', () {
    final modal = ModalBuilder('theme')
      ..addColorPicker(
        customId: 'accent',
        label: 'Accent',
        description: 'Color of the bot',
        defaultColor: Color('#ff8000'),
        isRequired: false,
      );

    expect(modal.build()['components'], [
      {
        'type': 18,
        'label': 'Accent',
        'description': 'Color of the bot',
        'component': {
          'type': 28,
          'custom_id': 'accent',
          'default': 0xff8000,
          'required': false,
        },
      },
    ]);
    expect(() => ColorPicker(''), throwsArgumentError);
  });

  test('Thumbnail sends its size, except the default one', () {
    final media = MediaItem.fromNetwork('https://example.com/a.png');

    expect(Thumbnail(media).toJson(), isNot(contains('size')));
    expect(Thumbnail(media, size: ThumbnailSize.small).toJson()['size'], 4);
  });
}
