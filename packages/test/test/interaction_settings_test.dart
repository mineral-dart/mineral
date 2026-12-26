import 'package:mineral_test/mineral_test.dart';
import 'package:mineral_test/src/simulators/interaction_payloads.dart';
import 'package:test/test.dart';

void main() {
  final user = TestUserBuilder().build();
  final guild = TestGuildBuilder().build();
  final channel = TestChannelBuilder().ofGuild(guild).build();
  final payloads = InteractionPayloads(SimulationIds());

  Map<String, dynamic> command({InteractionSettings? settings}) =>
      payloads.command(
        path: 'run',
        options: const {},
        user: user,
        channel: channel,
        guild: guild,
        memberOf: (_) => null,
        settings: settings ?? const InteractionSettings(),
      );

  test('locale defaults to en-US and no entitlement', () {
    final payload = command();

    expect(payload['locale'], 'en-US');
    expect(payload['guild_locale'], 'en-US');
    expect(payload['entitlements'], isEmpty);
  });

  test('locale and entitlements come from the settings', () {
    final payload = command(
      settings: const InteractionSettings(
        locale: 'fr',
        guildLocale: 'de',
        entitlements: [
          {'id': '1', 'sku_id': '2'},
        ],
      ),
    );

    expect(payload['locale'], 'fr');
    expect(payload['guild_locale'], 'de');
    expect(payload['entitlements'], [
      {'id': '1', 'sku_id': '2'},
    ]);
  });

  test('every simulate method accepts locale and entitlements', () async {
    final bot = await TestBot.create();
    addTearDown(bot.dispose);
    const sku = [
      {'id': '1'},
    ];

    await expectLater(
      bot.simulateCommand(
        'nope',
        invokedBy: user,
        locale: 'fr',
        entitlements: sku,
      ),
      throwsStateError,
    );
    await expectLater(
      bot.simulateButton(
        'nope',
        clickedBy: user,
        locale: 'fr',
        entitlements: sku,
      ),
      throwsStateError,
    );
    await expectLater(
      bot.simulateSelect(
        'nope',
        selectedBy: user,
        values: ['a'],
        locale: 'fr',
        entitlements: sku,
      ),
      throwsStateError,
    );
    await expectLater(
      bot.simulateModalSubmit(
        'nope',
        submittedBy: user,
        locale: 'fr',
        entitlements: sku,
      ),
      throwsStateError,
    );
  });
}
