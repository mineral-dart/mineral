import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/managers/message_manager.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/marshaller.dart';
import 'package:test/test.dart';

import '../helpers/fake_cache_provider.dart';
import '../helpers/fake_http_client.dart';
import '../helpers/fake_logger.dart';
import '../helpers/fake_websocket_orchestrator.dart';
import '../helpers/raw_payloads.dart';

const _guild = '100000000000000001';
const _user = '200000000000000001';
const _channel = '300000000000000001';
const _role = '500000000000000001';
const _message = '600000000000000001';
const _emoji = '700000000000000001';

Map<String, dynamic> _rawMessage() => {
  'id': _message,
  'type': 0,
  'channel_id': _channel,
  'author': rawUser(_user),
  'content': 'hello',
  'timestamp': '2024-01-01T00:00:00.000Z',
};

Map<String, dynamic> _rawMember({int flags = 0}) => {
  'user': rawUser(_user),
  'nick': 'nick',
  'roles': <String>[],
  'joined_at': '2024-01-01T00:00:00.000Z',
  'deaf': false,
  'mute': false,
  'flags': flags,
};

Map<String, dynamic> _rawChannel() => {
  'id': _channel,
  'type': 0,
  'guild_id': _guild,
  'name': 'general',
  'position': 0,
  'permission_overwrites': <dynamic>[],
};

void main() {
  late FakeHttpClient http;
  late FakeCacheProvider cache;
  late MarshallerContract marshaller;
  late DataStoreContract dataStore;
  late EntityContext ctx;

  setUp(() {
    http = FakeHttpClient();
    cache = FakeCacheProvider();
    final logger = FakeLogger();
    final data = composeDataLayer(
      marshallerLogger: logger,
      dataStoreLogger: logger,
      httpLogger: logger,
      cache: cache,
      httpClient: http,
      wss: FakeWebsocketOrchestrator(),
      runtimeState: RuntimeState(),
    );
    marshaller = data.marshaller;
    dataStore = data.dataStore;
    ctx = data.entityContext;
  });

  group('messages', () {
    test('getOrFail returns the message', () async {
      http.respond = (_) => _rawMessage();
      final messages = MessageManager<GuildMessage>(
        Snowflake.parse(_channel),
        ctx: ctx,
      );

      final message = await messages.getOrFail(Snowflake.parse(_message));

      expect(message.content, 'hello');
    });

    test('a sent message knows its guild', () async {
      http.respond = (_) => _rawMessage();

      final message = await dataStore.message.send<Message>(
        _guild,
        _channel,
        MessageBuilder.text('hello'),
      );

      expect(message.guildId.value, _guild);
      expect(
        cache.store['channels/$_channel/messages/$_message'],
        containsPair('guild_id', _guild),
      );
    });

    test('a reaction resolves its channel', () async {
      http.respond = (_) => _rawChannel();
      final reaction = MessageReaction(
        ctx: ctx,
        guildId: Snowflake.parse(_guild),
        channelId: Snowflake.parse(_channel),
        userId: Snowflake.parse(_user),
        messageId: Snowflake.parse(_message),
        emoji: PartialEmoji(null, 'a', false),
        isBurst: false,
        type: MessageReactionType.normal,
      );

      final channel = await reaction.resolveChannel<GuildTextChannel>();

      expect(http.calls.single.path, '/channels/$_channel');
      expect(channel.id.value, _channel);
    });
  });

  group('member', () {
    Future<Member> member({int flags = 0, DateTime? excludedUntil}) async {
      final raw = await marshaller.serializers.member.normalize({
        ..._rawMember(flags: flags),
        'communication_disabled_until': excludedUntil?.toIso8601String(),
        'guild_id': _guild,
      });
      http.respond = (_) => _rawMember();
      return marshaller.serializers.member.serialize(raw);
    }

    final started = MemberFlag.startedOnboarding.value;
    final bypass = MemberFlag.bypassedVerification.value;

    for (final (name, initial, act, expected) in [
      (
        'allowBypassVerification keeps the other flags',
        started,
        (Member m) => m.flags.allowBypassVerification(),
        started | bypass,
      ),
      (
        'disallowBypassVerification keeps the other flags',
        started | bypass,
        (Member m) => m.flags.disallowBypassVerification(),
        started,
      ),
      (
        'disallowBypassVerification accepts a member without the flag',
        started,
        (Member m) => m.flags.disallowBypassVerification(),
        started,
      ),
      (
        'sync sends the given flags',
        started,
        (Member m) => m.flags.sync([MemberFlag.bypassedVerification]),
        bypass,
      ),
    ]) {
      test(name, () async {
        await act(await member(flags: initial));

        expect(http.calls.single, (
          method: 'PATCH',
          path: '/guilds/$_guild/members/$_user',
        ));
        expect(http.requests.single.body, {'flags': expected});
      });
    }

    for (final (name, builder, body) in [
      ('mute', MemberBuilder(isMuted: true), {'mute': true}),
      ('deafen', MemberBuilder(isDeafened: false), {'deaf': false}),
      ('nickname', MemberBuilder(nickname: 'new'), {'nick': 'new'}),
    ]) {
      test('edit only sends the $name that was set', () async {
        await (await member()).edit(builder);

        expect(http.requests.single.body, body);
      });
    }

    for (final (name, act, duration) in [
      (
        'edit excludes for the given duration',
        (Member m) => m.edit(
          MemberBuilder(
            exclude: const Exclusion.set(duration: Duration(hours: 1)),
          ),
        ),
        const Duration(hours: 1),
      ),
      (
        'exclude uses the given duration',
        (Member m) => m.exclude(duration: const Duration(hours: 1)),
        const Duration(hours: 1),
      ),
      (
        'exclude without a duration uses the longest one Discord accepts',
        (Member m) => m.exclude(),
        const Duration(days: 28),
      ),
    ]) {
      test(name, () async {
        await act(await member());

        final body = http.requests.single.body as Map<String, dynamic>;
        expect(body.keys, ['communication_disabled_until']);
        final remaining = DateTime.parse(
          body['communication_disabled_until'] as String,
        ).difference(DateTime.now());
        expect(remaining, lessThan(duration));
        expect(remaining, greaterThan(duration - const Duration(minutes: 2)));
      });
    }

    for (final (name, act) in [
      (
        'edit removes the exclusion',
        (Member m) => m.edit(MemberBuilder(exclude: Exclusion.remove)),
      ),
      ('unExclude removes the exclusion', (Member m) => m.unExclude()),
    ]) {
      test(name, () async {
        await act(await member());

        expect(http.requests.single.body, {
          'communication_disabled_until': null,
        });
      });
    }

    test('is excluded until the end date', () async {
      final end = DateTime.now().toUtc().add(const Duration(hours: 1));

      final excluded = await member(excludedUntil: end);

      expect(excluded.isExcluded, isTrue);
      expect(excluded.excludedUntil, end);
    });

    test('is no longer excluded once the end date has passed', () async {
      final end = DateTime.now().toUtc().subtract(const Duration(hours: 1));

      final released = await member(excludedUntil: end);

      expect(released.isExcluded, isFalse);
      expect(released.excludedUntil, isNull);
      // ignore: deprecated_member_use_from_same_package
      expect(released.timeout.isTimeout, isFalse);
    });

    test('is not excluded without an end date', () async {
      expect((await member()).isExcluded, isFalse);
    });
  });

  test('a cached emoji keeps its roles', () async {
    await marshaller.serializers.role.normalize({
      ...rawRole(_role),
      'guild_id': _guild,
    });
    await marshaller.serializers.emojis.normalize({
      'id': _emoji,
      'name': 'wave',
      'roles': [_role],
      'guild_id': _guild,
    });

    final emoji = await dataStore.emoji.get(_guild, _emoji, false);

    expect(emoji!.roles.keys.map((id) => id.value), [_role]);
    expect(http.calls, isEmpty);
  });

  group('attached files', () {
    late File file;

    setUp(() {
      final root = Directory.systemTemp.createTempSync('attachments');
      addTearDown(() => root.deleteSync(recursive: true));
      file = File('${root.path}/file')
        ..writeAsBytesSync(Uint8List.fromList([1, 2, 3]));
      http.respond = (_) => _rawMessage();
    });

    MediaItem media(String name) => MediaItem.fromFile(file, name);
    MessageBuilder gallery() => MessageBuilder()..addGallery([media('a.png')]);
    MessageBuilder section() => MessageBuilder()
      ..addSection(
        builder: MessageBuilder.text('text'),
        thumbnail: Thumbnail(media('a.png')),
      );
    MessageBuilder container(MessageBuilder content) =>
        MessageBuilder()..addContainer(builder: content);

    for (final (name, build) in [
      (
        'a file in a container',
        () => container(
          MessageBuilder()..addFile(AttachedFile.fromFile(file, 'a.png')),
        ),
      ),
      ('a gallery in a container', () => container(gallery())),
      ('a section thumbnail', section),
      ('a section thumbnail in a container', () => container(section())),
    ]) {
      test('$name is uploaded', () async {
        await dataStore.message.send<Message>(_guild, _channel, build());

        final request = http.requests.single;
        expect(request.files.map((e) => (e.field, e.filename)), [
          ('files[0]', 'a.png'),
        ]);
        expect(await request.files.single.finalize().toBytes(), [1, 2, 3]);
        expect(jsonEncode(request.body), isNot(contains('[1,2,3]')));
        expect(jsonEncode(request.body), contains('attachment://a.png'));
      });
    }

    test('every file has its own index', () async {
      final content = MessageBuilder()
        ..addGallery([media('a.png'), media('b.png')])
        ..addSection(
          builder: MessageBuilder.text('text'),
          thumbnail: Thumbnail(media('c.png')),
        );

      await dataStore.message.send<Message>(
        _guild,
        _channel,
        container(content)..addFile(AttachedFile.fromFile(file, 'd.png')),
      );

      expect(http.requests.single.files.map((e) => (e.field, e.filename)), [
        ('files[0]', 'a.png'),
        ('files[1]', 'b.png'),
        ('files[2]', 'c.png'),
        ('files[3]', 'd.png'),
      ]);
    });
  });

  test('every documented entitlement type is known', () {
    expect(
      [for (var value = 1; value <= 8; value++) EntitlementType.from(value)],
      [
        EntitlementType.purchase,
        EntitlementType.premiumSubscription,
        EntitlementType.developerGift,
        EntitlementType.testModePurchase,
        EntitlementType.freePurchase,
        EntitlementType.userGift,
        EntitlementType.premiumPurchase,
        EntitlementType.applicationSubscription,
      ],
    );
  });
}
