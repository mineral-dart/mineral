import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/ioc_test_helper.dart';
import '../helpers/mocks.dart';
import '../packets/helpers/packet_test_helpers.dart';

// ── Fake interaction part that captures sendAutocompleteResult calls ──────────

final class _FakeInteractionPart implements InteractionPartContract {
  final List<({Snowflake id, String token, List<Choice> choices})>
  autocompleteResults = [];

  @override
  Future<void> sendAutocompleteResult(
    Snowflake id,
    String token,
    List<Choice> choices,
  ) async {
    autocompleteResults.add((id: id, token: token, choices: choices));
  }

  // All other methods are not exercised in these tests.
  @override
  Future<void> replyInteraction(
    Snowflake id,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  ) async => throw UnimplementedError();
  @override
  Future<void> editInteraction(
    Snowflake botId,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  ) async => throw UnimplementedError();
  @override
  Future<void> deleteInteraction(Snowflake botId, String token) async =>
      throw UnimplementedError();
  @override
  Future<void> noReplyInteraction(
    Snowflake id,
    String token,
    bool ephemeral,
  ) async => throw UnimplementedError();
  @override
  Future<Snowflake> createFollowup(
    Snowflake botId,
    String token,
    MessageBuilder builder,
    bool ephemeral,
  ) async => throw UnimplementedError();
  @override
  Future<void> editFollowup(
    Snowflake botId,
    String token,
    Snowflake messageId,
    MessageBuilder builder,
    bool ephemeral,
  ) async => throw UnimplementedError();
  @override
  Future<void> deleteFollowup(
    Snowflake botId,
    String token,
    Snowflake messageId,
  ) async => throw UnimplementedError();
  @override
  Future<void> waitInteraction(Snowflake id, String token) async =>
      throw UnimplementedError();
  @override
  Future<void> sendModal(
    Snowflake id,
    String token,
    ModalBuilder modal,
  ) async => throw UnimplementedError();
}

// ── Helpers ───────────────────────────────────────────────────────────────────

CommandInteractionManager _buildManager({
  required MockDataStore dataStore,
  required MarshallerContract marshaller,
}) {
  return CommandInteractionManager(
    dataStore: dataStore,
    marshaller: marshaller,
    ctx: EntityContext(
      datastore: dataStore,
      wss: FakeWebsocketOrchestrator(),
      logger: marshaller.logger,
      runtimeState: RuntimeState(),
    ),
  );
}

final class _RecordingMemberPart extends Mock implements MemberPartContract {
  final Member? _member;
  final Exception? error;
  final List<String> calls = [];
  _RecordingMemberPart(this._member, {this.error});

  @override
  Future<Member?> get(Object guildId, Object id, bool force) async {
    calls.add('$guildId/$id/$force');
    if (error != null) {
      throw error!;
    }
    return _member;
  }
}

Member _buildMember(EntityContext ctx, String guildId, String userId) {
  final memberId = Snowflake.parse(userId);
  final parsedGuildId = Snowflake.parse(guildId);
  return Member(
    ctx: ctx,
    id: memberId,
    username: 'nelly',
    nickname: null,
    globalName: 'Nelly',
    discriminator: null,
    assets: MemberAssets(avatar: null, avatarDecoration: null, banner: null),
    flags: MemberFlagsManager([], ctx: ctx),
    premiumSince: null,
    publicFlags: null,
    roles: MemberRoleManager([], parsedGuildId, memberId, ctx: ctx),
    isBot: false,
    isPending: false,
    timeout: MemberTimeout(duration: null),
    mfaEnabled: false,
    locale: null,
    premiumType: PremiumTier.none,
    joinedAt: null,
    permissions: Permissions.fromInt(0),
    accentColor: null,
    guildId: parsedGuildId,
  );
}

User _buildUser(EntityContext ctx, String userId) {
  return User(
    ctx: ctx,
    id: Snowflake.parse(userId),
    username: 'nelly',
    discriminator: '0',
    avatar: null,
    bot: false,
    system: false,
    mfaEnabled: false,
    locale: 'en-US',
    verified: true,
    email: null,
    flags: 0,
    premiumType: PremiumTier.none,
    publicFlags: 0,
    assets: UserAssets(avatar: null, avatarDecoration: null, banner: null),
    createdAt: DateTime.now(),
    presence: null,
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  group('CommandInteractionManager.handleAutocomplete', () {
    late _FakeInteractionPart fakePart;
    late MockDataStore fakeDataStore;
    late FakeLogger logger;
    late FakeMarshaller marshaller;
    late CommandInteractionManager manager;
    late void Function() restoreIoc;

    setUp(() {
      fakePart = _FakeInteractionPart();
      fakeDataStore = MockDataStore();
      when(() => fakeDataStore.interaction).thenReturn(fakePart);
      logger = FakeLogger();
      marshaller = FakeMarshaller(logger: logger);

      final testIoc = createTestIoc(marshaller: marshaller);
      restoreIoc = testIoc.restore;

      manager = _buildManager(dataStore: fakeDataStore, marshaller: marshaller);
    });

    tearDown(() {
      restoreIoc();
    });

    // ── Registration tests ──────────────────────────────────────────────────

    group('handler registration via addCommand', () {
      test('registers autocomplete handler for top-level option', () async {
        String? capturedValue;

        final command = CommandDeclarationBuilder()
          ..setName('search')
          ..setDescription('Search something')
          ..addOption(
            Option.string(
              name: 'query',
              description: 'The search query',
              autocomplete: true,
              onAutocomplete: (ctx) {
                capturedValue = ctx.value;
                return [Choice('Result', 'result')];
              },
            ),
          )
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '111111111111111111',
          'token': 'test-token',
          'data': {
            'name': 'search',
            'options': [
              {'name': 'query', 'type': 3, 'value': 'hello', 'focused': true},
            ],
          },
        });

        expect(capturedValue, 'hello');
        expect(fakePart.autocompleteResults, hasLength(1));
      });

      test('sends choices to correct interaction endpoint', () async {
        final command = CommandDeclarationBuilder()
          ..setName('pick')
          ..setDescription('Pick an item')
          ..addOption(
            Option.string(
              name: 'item',
              description: 'An item',
              autocomplete: true,
              onAutocomplete: (ctx) => [
                Choice('Alpha', 'alpha'),
                Choice('Beta', 'beta'),
              ],
            ),
          )
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '222222222222222222',
          'token': 'my-token',
          'data': {
            'name': 'pick',
            'options': [
              {'name': 'item', 'type': 3, 'value': 'al', 'focused': true},
            ],
          },
        });

        expect(fakePart.autocompleteResults, hasLength(1));
        final result = fakePart.autocompleteResults.first;
        expect(result.token, 'my-token');
        expect(result.id.value, '222222222222222222');
        expect(result.choices, hasLength(2));
        expect(result.choices[0].name, 'Alpha');
        expect(result.choices[1].name, 'Beta');
      });

      test(
        'registers autocomplete handler for a CommandDefinitionBuilder '
        '(forwards through .declaration to its inner command, #478)',
        () async {
          String? capturedValue;

          final definition = CommandDefinitionBuilder();
          definition.command
            ..setName('lookup')
            ..setDescription('Look something up')
            ..addOption(
              Option.string(
                name: 'query',
                description: 'The search query',
                autocomplete: true,
                onAutocomplete: (ctx) {
                  capturedValue = ctx.value;
                  return [Choice('Result', 'result')];
                },
              ),
            )
            ..setHandle((ctx, opts) {});

          manager.addCommand(definition);

          await manager.handleAutocomplete({
            'id': '888888888888888888',
            'token': 'test-token',
            'data': {
              'name': 'lookup',
              'options': [
                {'name': 'query', 'type': 3, 'value': 'hello', 'focused': true},
              ],
            },
          });

          expect(capturedValue, 'hello');
          expect(fakePart.autocompleteResults, hasLength(1));
        },
      );

      test('does not register autocomplete handlers for a UserCommandBuilder '
          '(declaration is null, #478)', () async {
        final command = UserCommandBuilder()
          ..setName('Get user info')
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '999999999999999999',
          'token': 'tok',
          'data': {
            'name': 'Get user info',
            'options': [
              {'name': 'q', 'type': 3, 'value': 'x', 'focused': true},
            ],
          },
        });

        expect(fakePart.autocompleteResults, isEmpty);
        expect(
          logger.warnings,
          contains(
            contains(
              'No autocomplete handler for command "Get user info" '
              'option "q"',
            ),
          ),
        );
      });
    });

    // ── Context correctness ─────────────────────────────────────────────────

    group('AutocompleteContext values', () {
      test('focused name and value are passed correctly', () async {
        AutocompleteContext? capturedCtx;

        final command = CommandDeclarationBuilder()
          ..setName('greet')
          ..setDescription('Greet someone')
          ..addOption(
            Option.string(
              name: 'username',
              description: 'User to greet',
              autocomplete: true,
              onAutocomplete: (ctx) {
                capturedCtx = ctx;
                return [];
              },
            ),
          )
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '333333333333333333',
          'token': 'tok',
          'data': {
            'name': 'greet',
            'options': [
              {'name': 'username', 'type': 3, 'value': 'ali', 'focused': true},
            ],
          },
        });

        expect(capturedCtx, isNotNull);
        expect(capturedCtx!.name, 'username');
        expect(capturedCtx!.value, 'ali');
      });

      test('non-focused options are collected into context.options', () async {
        AutocompleteContext? capturedCtx;

        final command = CommandDeclarationBuilder()
          ..setName('filter')
          ..setDescription('Filter results')
          ..addOption(
            Option.string(
              name: 'query',
              description: 'Search query',
              autocomplete: true,
              onAutocomplete: (ctx) {
                capturedCtx = ctx;
                return [];
              },
            ),
          )
          ..addOption(Option.integer(name: 'limit', description: 'Max results'))
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '444444444444444444',
          'token': 'tok',
          'data': {
            'name': 'filter',
            'options': [
              {'name': 'query', 'type': 3, 'value': 'foo', 'focused': true},
              {'name': 'limit', 'type': 4, 'value': 10},
            ],
          },
        });

        expect(capturedCtx, isNotNull);
        expect(capturedCtx!.options['limit'], 10);
        // focused option itself should not be in options map
        expect(capturedCtx!.options.containsKey('query'), isFalse);
      });
    });

    group('AutocompleteContext invoker', () {
      const guildId = '41771983423143937';
      const userId = '80351110224678912';

      Map<String, dynamic> userJson() => {
        'id': userId,
        'username': 'nelly',
        'discriminator': '0',
        'global_name': 'Nelly',
        'avatar': '8342729096ea3675442027381ff50dfe',
      };

      Map<String, dynamic> autocompletePayload(Map<String, dynamic> extra) => {
        'id': '786008729715212338',
        'application_id': '775799577604522054',
        'type': 4,
        'token': 'A_UNIQUE_TOKEN',
        'version': 1,
        'channel_id': '645027906669510667',
        'locale': 'en-US',
        'data': {
          'id': '771825006014889984',
          'name': 'search',
          'type': 1,
          'options': [
            {'name': 'query', 'type': 3, 'value': 'hel', 'focused': true},
          ],
        },
        ...extra,
      };

      Future<AutocompleteContext?> run(Map<String, dynamic> payload) async {
        AutocompleteContext? captured;
        manager.addCommand(
          CommandDeclarationBuilder()
            ..setName('search')
            ..setDescription('Search something')
            ..addOption(
              Option.string(
                name: 'query',
                description: 'The search query',
                autocomplete: true,
                onAutocomplete: (ctx) {
                  captured = ctx;
                  return [];
                },
              ),
            )
            ..setHandle((ctx, opts) {}),
        );
        await manager.handleAutocomplete(payload);
        return captured;
      }

      test('exposes the member and the guild in a guild', () async {
        final ctx = buildCtx(dataStore: fakeDataStore);
        final guild = buildMinimalGuild(guildId, ctx);
        final member = _buildMember(ctx, guildId, userId);
        final memberPart = _RecordingMemberPart(member);
        when(() => fakeDataStore.guild).thenReturn(FakeGuildPart(guild));
        when(() => fakeDataStore.member).thenReturn(memberPart);

        final captured = await run(
          autocompletePayload({
            'guild_id': guildId,
            'member': {
              'user': userJson(),
              'roles': ['1'],
              'premium_since': null,
              'permissions': '2147483647',
              'pending': false,
              'nick': null,
              'joined_at': '2015-04-26T06:26:56.936000+00:00',
              'deaf': false,
              'mute': false,
            },
          }),
        );

        expect(captured!.interactionId?.value, '786008729715212338');
        expect(captured.userId?.value, userId);
        expect(captured.member, same(member));
        expect(captured.guild, same(guild));
        expect(captured.user, isNull);
        expect(memberPart.calls, ['$guildId/$userId/false']);
      });

      Map<String, dynamic> guildPayload() => {
        'guild_id': guildId,
        'member': {
          'user': userJson(),
          'roles': ['1'],
          'permissions': '2147483647',
          'joined_at': '2015-04-26T06:26:56.936000+00:00',
        },
      };

      test('leaves the member null on a cache miss', () async {
        final ctx = buildCtx(dataStore: fakeDataStore);
        final guild = buildMinimalGuild(guildId, ctx);
        when(() => fakeDataStore.guild).thenReturn(FakeGuildPart(guild));
        when(() => fakeDataStore.member).thenReturn(_RecordingMemberPart(null));

        final captured = await run(autocompletePayload(guildPayload()));

        expect(captured!.member, isNull);
        expect(captured.guild, same(guild));
        expect(captured.userId?.value, userId);
      });

      test('still calls the handler when a lookup throws', () async {
        final ctx = buildCtx(dataStore: fakeDataStore);
        final guild = buildMinimalGuild(guildId, ctx);
        when(() => fakeDataStore.guild).thenReturn(FakeGuildPart(guild));
        when(() => fakeDataStore.member).thenReturn(
          _RecordingMemberPart(null, error: Exception('rate limited')),
        );

        final captured = await run(autocompletePayload(guildPayload()));

        expect(captured!.value, 'hel');
        expect(captured.member, isNull);
        expect(captured.guild, same(guild));
        expect(fakePart.autocompleteResults, hasLength(1));
        expect(
          logger.warnings,
          contains(contains('could not resolve member $userId')),
        );
      });

      test('exposes the user and no guild in a DM', () async {
        final user = _buildUser(buildCtx(dataStore: fakeDataStore), userId);
        when(() => fakeDataStore.user).thenReturn(FakeUserPart(user));
        when(() => fakeDataStore.guild).thenThrow(StateError('no guild'));

        final captured = await run(autocompletePayload({'user': userJson()}));

        expect(captured!.userId?.value, userId);
        expect(captured.user, same(user));
        expect(captured.member, isNull);
        expect(captured.guild, isNull);
      });

      test('stays usable when the payload carries no invoker', () async {
        final captured = await run(autocompletePayload({}));

        expect(captured!.value, 'hel');
        expect(captured.userId, isNull);
        expect(captured.member, isNull);
        expect(captured.user, isNull);
        expect(captured.guild, isNull);
      });
    });

    // ── Edge cases ──────────────────────────────────────────────────────────

    group('edge cases', () {
      test('logs warning when no handler registered for command', () async {
        await manager.handleAutocomplete({
          'id': '111111111111111111',
          'token': 'tok',
          'data': {
            'name': 'unknown',
            'options': [
              {'name': 'q', 'type': 3, 'value': 'x', 'focused': true},
            ],
          },
        });

        expect(fakePart.autocompleteResults, isEmpty);
        expect(
          logger.warnings,
          contains(
            contains(
              'No autocomplete handler for command "unknown" option "q"',
            ),
          ),
        );
      });

      test('caps choices at 25', () async {
        final command = CommandDeclarationBuilder()
          ..setName('big')
          ..setDescription('Lots of choices')
          ..addOption(
            Option.string(
              name: 'item',
              description: 'An item',
              autocomplete: true,
              onAutocomplete: (ctx) =>
                  List.generate(30, (i) => Choice('Item $i', 'item_$i')),
            ),
          )
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '555555555555555555',
          'token': 'tok',
          'data': {
            'name': 'big',
            'options': [
              {'name': 'item', 'type': 3, 'value': '', 'focused': true},
            ],
          },
        });

        expect(fakePart.autocompleteResults, hasLength(1));
        expect(fakePart.autocompleteResults.first.choices, hasLength(25));
      });

      test('logs warning when no focused option in payload', () async {
        final command = CommandDeclarationBuilder()
          ..setName('nofocus')
          ..setDescription('No focused option')
          ..addOption(
            Option.string(
              name: 'q',
              description: 'A query',
              autocomplete: true,
              onAutocomplete: (ctx) => [],
            ),
          )
          ..setHandle((ctx, opts) {});

        manager.addCommand(command);

        await manager.handleAutocomplete({
          'id': '666666666666666666',
          'token': 'tok',
          'data': {
            'name': 'nofocus',
            'options': [
              // No focused: true
              {'name': 'q', 'type': 3, 'value': 'x'},
            ],
          },
        });

        expect(fakePart.autocompleteResults, isEmpty);
        expect(logger.warnings, contains(contains('No focused option found')));
      });

      test(
        'does not break when a non-autocomplete option exists alongside autocomplete one',
        () async {
          bool handlerCalled = false;

          final command = CommandDeclarationBuilder()
            ..setName('mixed')
            ..setDescription('Mixed options')
            ..addOption(
              Option.string(
                name: 'ac',
                description: 'Autocomplete option',
                autocomplete: true,
                onAutocomplete: (ctx) {
                  handlerCalled = true;
                  return [Choice('X', 'x')];
                },
              ),
            )
            ..addOption(Option.boolean(name: 'flag', description: 'A flag'))
            ..setHandle((ctx, opts) {});

          manager.addCommand(command);

          await manager.handleAutocomplete({
            'id': '777777777777777777',
            'token': 'tok',
            'data': {
              'name': 'mixed',
              'options': [
                {'name': 'ac', 'type': 3, 'value': 'x', 'focused': true},
                {'name': 'flag', 'type': 5, 'value': true},
              ],
            },
          });

          expect(handlerCalled, isTrue);
          expect(fakePart.autocompleteResults, hasLength(1));
        },
      );
    });
  });
}
