import 'dart:io';

import 'package:mineral/mineral.dart';
import 'package:test/test.dart';

List<String> _exports(String library) => [
  for (final match in RegExp(
    r"^export '([^']+)'",
    multiLine: true,
  ).allMatches(File('lib/$library').readAsStringSync()))
    match.group(1)!,
];

void main() {
  test('mineral.dart gives the types a bot needs', () {
    expect([
      InteractionContract,
      LogLevel,
      LoggerContract,
      InteractiveButton,
      InteractiveModal,
      InteractiveSelectMenu,
      StorageContract,
      CacheConfig,
      CacheTtlPolicy,
      FileStorage,
      MemoryStorage,
      Placeholder,
      EnvPlaceholder,
      HttpStatusException,
      GuildMemberAddEvent,
      ClientBuilder,
    ], everyElement(isA<Type>()));
  });

  test('mineral.dart exports the implementations one by one', () {
    final source = File('lib/mineral.dart').readAsStringSync();

    expect(
      source,
      contains(
        RegExp(r"export 'package:mineral/services\.dart'\s+show [^;]+;"),
      ),
    );
    expect(source, isNot(contains('src/infrastructure')));
    for (final name in ['HttpClient', 'EncoderStrategy', 'Marshaller']) {
      expect(source, isNot(contains(name)));
    }
  });

  test('contracts.dart exports the domain only', () {
    expect(
      _exports('contracts.dart'),
      everyElement(
        anyOf(
          startsWith('package:mineral/src/domains/'),
          startsWith('package:mineral/src/api/'),
        ),
      ),
    );
    final source = File('lib/contracts.dart').readAsStringSync();
    for (final manager in [
      'CommandInteractionManager',
      'InteractiveComponentManager',
    ]) {
      expect(source, isNot(contains(RegExp('$manager(?!Contract)'))));
    }
  });
}
