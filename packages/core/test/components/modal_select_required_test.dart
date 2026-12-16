import 'package:mineral/api.dart';
import 'package:test/test.dart';

Map<String, dynamic> _component(ModalBuilder builder) {
  final rows = builder.build()['components'] as List;
  return (rows.single as Map<String, dynamic>)['component']
      as Map<String, dynamic>;
}

void main() {
  final menus = <String, SelectMenu Function()>{
    'string': () => SelectMenu.text('s', [
      SelectMenuOption<String>(label: 'A', value: 'a'),
    ]),
    'user': () => SelectMenu.user('u'),
    'role': () => SelectMenu.role('r'),
    'mentionable': () => SelectMenu.mentionable('m'),
    'channel': () => SelectMenu.channel('c'),
  };

  for (final entry in menus.entries) {
    group('${entry.key} select in a modal', () {
      test('carries required false when isRequired is false', () {
        final modal = ModalBuilder('m')
          ..addSelectMenu(label: 'L', menu: entry.value(), isRequired: false);

        expect(_component(modal)['required'], isFalse);
      });

      test('carries required true when isRequired is true', () {
        final modal = ModalBuilder('m')
          ..addSelectMenu(label: 'L', menu: entry.value(), isRequired: true);

        expect(_component(modal)['required'], isTrue);
      });

      test('omits required when isRequired is null', () {
        final modal = ModalBuilder('m')
          ..addSelectMenu(label: 'L', menu: entry.value());

        expect(_component(modal).containsKey('required'), isFalse);
      });

      test('does not change the menu JSON outside a modal', () {
        final menu = entry.value();
        final before = menu.toJson();
        ModalBuilder(
          'm',
        ).addSelectMenu(label: 'L', menu: menu, isRequired: false);

        expect(menu.toJson(), before);
        expect(menu.toJson().containsKey('required'), isFalse);
      });
    });
  }
}
