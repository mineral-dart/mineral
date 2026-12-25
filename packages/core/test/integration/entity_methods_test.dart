import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/guild/audit_log/actions/message.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/marshaller.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/audit_logs/message.dart';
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

  group('get of an unknown item', () {
    final guild = Snowflake.parse(_guild);

    Map<String, Future<Object?> Function()> lookups() => {
      'members': () => MemberManager(guild, ctx: ctx).get(_user),
      'roles': () => RoleManager(guild, ctx: ctx).get(_role),
      'emojis': () => EmojiManager(guild, ctx: ctx).get(_emoji),
      'stickers': () => StickerManager(guild, ctx: ctx).get(_emoji),
      'rules': () => RulesManager(guild, ctx: ctx).get(_role),
      'scheduled events': () =>
          ScheduledEventManager(guild, ctx: ctx).get(_role),
      'application emojis': () =>
          ApplicationEmojiManager(guild, ctx: ctx).get(_emoji),
      'channels': () => ChannelManager<GuildChannel>(
        guild,
        ctx: ctx,
        afkChannelId: null,
        systemChannelId: null,
        rulesChannelId: null,
        publicUpdatesChannelId: null,
        safetyAlertsChannelId: null,
      ).get(_channel),
      'messages': () => MessageManager<GuildMessage>(
        Snowflake.parse(_channel),
        ctx: ctx,
      ).get(Snowflake.parse(_message)),
    };

    test('returns null when Discord answers 404', () async {
      http.respond = (_) => HttpStatus.notFound;

      for (final MapEntry(:key, :value) in lookups().entries) {
        expect(await value(), isNull, reason: key);
      }
      expect(http.calls, isNotEmpty);
    });

    test('still throws on any other error', () async {
      http.respond = (_) => HttpStatus.forbidden;

      for (final MapEntry(:key, :value) in lookups().entries) {
        await expectLater(
          value(),
          throwsA(
            isA<HttpStatusException>()
                .having((e) => e.statusCode, 'statusCode', 403)
                .having((e) => e, 'type', isA<HttpException>()),
          ),
          reason: key,
        );
      }
    });

    test('messages.getOrFail throws a StateError', () async {
      http.respond = (_) => HttpStatus.notFound;
      final messages = MessageManager<GuildMessage>(
        Snowflake.parse(_channel),
        ctx: ctx,
      );

      await expectLater(
        messages.getOrFail(Snowflake.parse(_message)),
        throwsStateError,
      );
    });
  });

  group('a channel with messages', () {
    final types = {
      'text': 0,
      'direct message': 1,
      'voice': 2,
      'announcement': 5,
      'public thread': 11,
      'private thread': 12,
      'stage': 13,
    };

    for (final MapEntry(key: name, value: type) in types.entries) {
      test('$name sends a message through the common type', () async {
        http.respond = (request) => request.url.path.endsWith('/messages')
            ? _rawMessage()
            : {
                ..._rawChannel(),
                'type': type,
                if (type == 1) 'recipients': [rawUser(_user)],
                if (type == 11 || type == 12) ...{
                  'owner_id': _user,
                  'message_count': 0,
                  'member_count': 1,
                  'rate_limit_per_user': 0,
                  'flags': 0,
                  'thread_metadata': {
                    'archived': false,
                    'auto_archive_duration': 60,
                    'archive_timestamp': '2024-01-01T00:00:00.000Z',
                    'locked': false,
                  },
                },
              };

        final channel = await dataStore.channel.get<Channel>(_channel, false);
        final Message sent = await (channel! as MessageChannel).send(
          MessageBuilder.text('hello'),
        );

        expect(sent.content, 'hello');
      });
    }
  });

  group('the guild of a message', () {
    const target = '300000000000000002';

    Future<GuildTextChannel> channel() async {
      http.respond = (request) => switch (request.url.path) {
        '/channels/$_channel' => _rawChannel(),
        '/channels/$target' => {..._rawChannel(), 'id': target},
        '/channels/$target/messages' => {
          ..._rawMessage(),
          'channel_id': target,
        },
        '/channels/$_channel/messages/pins' => {
          'items': [
            {'pinned_at': '2024-01-01T00:00:00.000Z', 'message': _rawMessage()},
          ],
          'has_more': false,
        },
        '/channels/$_channel/messages' when request.body == null => [
          _rawMessage(),
        ],
        '/guilds/$_guild/messages/search' => {
          'messages': [
            [_rawMessage()],
          ],
          'total_results': 1,
        },
        _ => _rawMessage(),
      };
      final channel = await dataStore.channel.get<GuildTextChannel>(
        _channel,
        false,
      );
      return channel!;
    }

    Future<Message> sent() async =>
        (await channel()).send<Message>(MessageBuilder.text('hello'));

    final id = Snowflake.parse(_message);
    final poll = Poll(
      question: PollQuestion(content: 'Ready?'),
      answers: [PollAnswer(content: 'Yes')],
      expireAt: const Duration(hours: 1),
      isAllowMultiple: false,
    );

    final operations = <String, Future<GuildMessage> Function()>{
      'get': () async => (await (await channel()).messages.get(id))!,
      'fetch': () async =>
          (await (await channel()).messages.fetch()).values.single,
      'fetchPins': () async =>
          (await (await channel()).messages.fetchPins()).items.single.message,
      'sendPoll': () async => (await channel()).sendPoll<Message>(poll),
      'reply': () async =>
          (await sent()).reply<Message>(MessageBuilder.text('hello')),
      'forward': () async =>
          (await sent()).forward<Message>(Snowflake.parse(target)),
      'updateAttachments': () async =>
          (await sent()).updateAttachments<Message>([]),
      'search': () async {
        await channel();
        final result = await dataStore.message.search(
          _guild,
          MessageSearchQuery(),
        );
        return result.messages.single;
      },
      'reaction.resolveMessage': () async {
        await channel();
        return MessageReaction(
          ctx: ctx,
          guildId: Snowflake.parse(_guild),
          channelId: Snowflake.parse(_channel),
          userId: Snowflake.parse(_user),
          messageId: id,
          emoji: PartialEmoji(null, 'a', false),
          isBurst: false,
          type: MessageReactionType.normal,
        ).resolveMessage<GuildMessage>();
      },
      'a cached message without its guild': () async {
        final text = await channel();
        await marshaller.serializers.message.normalize(_rawMessage());
        return text.messages.getOrFail(id);
      },
    };

    for (final MapEntry(key: name, value: run) in operations.entries) {
      test('is known after $name', () async {
        final message = await run();

        expect(message.guildId.value, _guild);
      });
    }

    test('stays in the cache after an edit', () async {
      final message = await sent();

      await message.edit(MessageBuilder.text('edited'));

      expect(
        cache.store['channels/$_channel/messages/$_message'],
        containsPair('guild_id', _guild),
      );
    });

    test('a forward succeeds when the target channel is unreadable', () async {
      final message = await sent();
      http.respond = (request) => request.url.path == '/channels/$target'
          ? HttpStatus.forbidden
          : {..._rawMessage(), 'channel_id': target};

      final forwarded = await message.forward<Message>(Snowflake.parse(target));

      expect(forwarded.channelId.value, target);
    });
  });

  test('a pin audit log resolves the pinned message', () async {
    http.respond = (_) => _rawMessage();
    final log =
        await messagePinAuditLogHandler({
              'guild_id': _guild,
              'user_id': _user,
              'target_id': _user,
              'options': {'channel_id': _channel, 'message_id': _message},
            }, ctx)
            as MessagePinAuditLog;

    final message = await log.resolveMessage();

    expect(http.calls.single.path, '/channels/$_channel/messages/$_message');
    expect(message.guildId.value, _guild);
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
