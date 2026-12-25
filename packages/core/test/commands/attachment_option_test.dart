import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/commands/command_interaction_dispatcher.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mocktail/mocktail.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/ioc_test_helper.dart';
import '../helpers/mocks.dart';
import '../helpers/raw_payloads.dart';

/// Builds a [MockDataStore] pre-stubbed with channel (returns null) and user
/// (returns a minimal User) — the only parts exercised by the dispatcher tests.
MockDataStore _buildFakeDataStore() {
  final ds = MockDataStore();

  // channel part: always returns null (no active DM / guild channel lookup)
  final channelPart = MockChannelPart();
  when(
    () => channelPart.get<Channel>(any(), any()),
  ).thenAnswer((_) async => null);
  when(() => ds.channel).thenReturn(channelPart);

  // user part: returns a minimal User for any id
  final ctx = fakeEntityContext();
  final userPart = _FakeUserPart(ctx);
  when(() => ds.user).thenReturn(userPart);

  return ds;
}

final class _FakeUserPart implements UserPartContract {
  final EntityContext _ctx;
  _FakeUserPart(this._ctx);

  @override
  Future<User?> get(Object id, bool force) async {
    return User(
      ctx: _ctx,
      id: Snowflake.parse(id.toString()),
      username: 'TestUser',
      discriminator: '0001',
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
}

const _attachmentId = '555555555555555555';

Map<String, dynamic> _rawAttachment() => {
  'id': _attachmentId,
  'filename': 'report.pdf',
  'content_type': 'application/pdf',
  'size': 4096,
  'url': 'https://cdn.discordapp.com/attachments/1/2/report.pdf',
  'proxy_url': 'https://media.discordapp.net/attachments/1/2/report.pdf',
};

Map<String, dynamic> _interaction({required Map<String, dynamic> data}) => {
  'id': '111111111111111111',
  'application_id': '222222222222222222',
  'token': 'fake-token',
  'version': 1,
  'channel_id': '333333333333333333',
  'member': {'user': rawUser('444444444444444444')},
  'data': data,
};

void main() {
  group('attachment option', () {
    late CommandInteractionDispatcher dispatcher;
    late FakeCommandInteractionManager manager;
    late FakeLogger logger;
    late void Function() restoreIoc;

    setUp(() {
      final testIoc = createTestIoc();
      logger = testIoc.logger;
      restoreIoc = testIoc.restore;
      manager = FakeCommandInteractionManager();
      final fakeMarshaller = FakeMarshaller(logger: logger);
      final fakeDataStore = _buildFakeDataStore();
      dispatcher = CommandInteractionDispatcher(
        manager,
        marshaller: fakeMarshaller,
        dataStore: fakeDataStore,
        ctx: fakeEntityContext(),
      );
      testIoc.container
        ..bind<MarshallerContract>(() => fakeMarshaller)
        ..bind<DataStoreContract>(() => fakeDataStore);
    });

    tearDown(() => restoreIoc());

    Future<CommandOptions> dispatch(Map<String, dynamic> data) async {
      late CommandOptions received;
      manager.commandsHandler.add(
        CommandRegistration(
          name: 'upload',
          handler: (ctx, opts) => received = opts as CommandOptions,
          declaredOptions: [],
        ),
      );
      await dispatcher.dispatch(_interaction(data: data));
      return received;
    }

    test('resolves the option value into an Attachment', () async {
      final opts = await dispatch({
        'name': 'upload',
        'guild_id': null,
        'options': [
          {'name': 'file', 'type': 11, 'value': _attachmentId},
        ],
        'resolved': {
          'attachments': {_attachmentId: _rawAttachment()},
        },
      });

      final attachment = opts.get<Attachment>('file')!;
      expect(attachment.id, Snowflake(_attachmentId));
      expect(attachment.filename, 'report.pdf');
      expect(attachment.size, 4096);
      expect(opts.require<Attachment>('file').contentType, 'application/pdf');
    });

    test('warns and passes the raw value when not resolved', () async {
      final opts = await dispatch({
        'name': 'upload',
        'guild_id': null,
        'options': [
          {'name': 'file', 'type': 11, 'value': _attachmentId},
        ],
      });

      expect(opts.get<String>('file'), _attachmentId);
      expect(logger.warnings, contains(contains(_attachmentId)));
    });
  });

  group('Option.attachment', () {
    test('omits file_types by default', () {
      final json = Option.attachment(
        name: 'file',
        description: 'A file',
      ).toJson();

      expect(json['type'], 11);
      expect(json.containsKey('file_types'), isFalse);
    });

    test('emits file_types when set', () {
      final json = Option.attachment(
        name: 'file',
        description: 'A file',
        fileTypes: ['image', '.pdf'],
      ).toJson();

      expect(json['file_types'], ['image', '.pdf']);
    });

    test('rejects more than 10 entries', () {
      expect(
        () => Option.attachment(
          name: 'file',
          description: 'A file',
          fileTypes: List.generate(11, (i) => '.e$i'),
        ),
        throwsArgumentError,
      );
    });

    test('rejects an invalid entry', () {
      for (final bad in ['pdf', 'document', '', '.']) {
        expect(
          () => Option.attachment(
            name: 'file',
            description: 'A file',
            fileTypes: [bad],
          ),
          throwsArgumentError,
          reason: bad,
        );
      }
    });

    test('accepts audio, video and exactly 10 entries', () {
      expect(
        () => Option.attachment(
          name: 'file',
          description: 'A file',
          fileTypes: ['audio', 'video', ...List.generate(8, (i) => '.e$i')],
        ),
        returnsNormally,
      );
    });
  });
}
