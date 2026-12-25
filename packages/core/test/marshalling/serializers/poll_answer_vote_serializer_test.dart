import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/common/entity_context.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/message_serializer.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/poll_answer_vote_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_logger.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/fake_websocket_orchestrator.dart';
import '../../helpers/serializer_round_trip.dart';
import '../../packets/helpers/packet_test_helpers.dart';

final class _MessagePart implements MessagePartContract {
  final Future<Message> Function() _build;
  final List<(Object, Object)> requested = [];

  _MessagePart(this._build);

  @override
  Future<T?> get<T extends BaseMessage>(
    Object channelId,
    Object id,
    bool force, {
    Object? guildId,
  }) async {
    requested.add((channelId, id));
    return await _build() as T;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _GuildPart implements GuildPartContract {
  final Guild Function() _build;
  final List<Object> requested = [];

  _GuildPart(this._build);

  @override
  Future<Guild> get(Object id, bool force) async {
    requested.add(id);
    return _build();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _DataStore implements DataStoreContract {
  @override
  final MessagePartContract message;

  @override
  final GuildPartContract guild;

  _DataStore(this.message, this.guild);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

void main() {
  group('PollAnswerVoteSerializer', () {
    late PollAnswerVoteSerializer serializer;
    late _MessagePart messagePart;
    late _GuildPart guildPart;
    late EntityContext ctx;

    setUp(() {
      late FakeMarshaller marshaller;
      messagePart = _MessagePart(() async {
        return MessageSerializer(marshaller, ctx).serialize({
          'id': '777888999',
          'channel_id': '111222333',
          'guild_id': '987654321',
          'author_id': '444555666',
          'content': 'Poll message',
          'embeds': <dynamic>[],
          'timestamp': '2024-01-15T10:30:00.000Z',
        });
      });
      guildPart = _GuildPart(() => buildMinimalGuild('987654321', ctx));
      ctx = EntityContext(
        datastore: _DataStore(messagePart, guildPart),
        wss: FakeWebsocketOrchestrator(),
        logger: FakeLogger(),
        runtimeState: RuntimeState(),
      );
      marshaller = FakeMarshaller(entityContext: ctx);
      serializer = PollAnswerVoteSerializer(marshaller, ctx);
    });

    Map<String, dynamic> wireVotes() => {
      'users': [
        {
          'id': '80351110224678912',
          'username': 'nelly',
          'discriminator': '0',
          'avatar': '8342729096ea3675442027381ff50dfe',
          'bot': false,
        },
        {
          'id': '80351110224678913',
          'username': 'bob',
          'discriminator': '0',
          'avatar': null,
        },
      ],
    };

    Map<String, dynamic> withDatastoreContext(
      Map<String, dynamic> wire, {
      Object? guildId,
    }) => {
      ...wire,
      'id': 2,
      'message_id': '777888999',
      'channel_id': '111222333',
      'guild_id': guildId,
    };

    group('round-trip (normalize -> serialize)', () {
      test('guild poll votes with id, message and guild merged by '
          'getPollVotes', () async {
        final raw = withDatastoreContext(wireVotes(), guildId: '987654321');

        await expectRoundTrip<PollAnswerVote>(serializer, raw, {
          'PollAnswerVote.id': (v) => expect(v.id, 2),
          'PollAnswerVote.voters': (v) {
            expect(v.voters.map((u) => u.username), ['nelly', 'bob']);
            expect(v.voters.first.id.value, '80351110224678912');
            expect(
              v.voters.first.assets.avatar?.hash,
              '8342729096ea3675442027381ff50dfe',
            );
            expect(v.voters.last.assets.avatar, isNull);
          },
          'PollAnswerVote.message': (v) {
            expect(v.message.id.value, '777888999');
            expect(messagePart.requested.single, ('111222333', '777888999'));
          },
          'PollAnswerVote.guild': (v) {
            expect(v.guild?.id.value, '987654321');
            expect(guildPart.requested.single, '987654321');
          },
        });
      });

      test(
        'DM poll votes carry a null guild_id and resolve no guild',
        () async {
          final raw = withDatastoreContext(wireVotes());

          await expectRoundTrip<PollAnswerVote>(serializer, raw, {
            'PollAnswerVote.guild': (v) => expect(v.guild, isNull),
            'PollAnswerVote.voters': (v) => expect(v.voters, hasLength(2)),
          });
          expect(guildPart.requested, isEmpty);
        },
      );

      test('answer nobody voted for has an empty users list', () async {
        final raw = withDatastoreContext({'users': <dynamic>[]});

        await expectRoundTrip<PollAnswerVote>(serializer, raw, {
          'PollAnswerVote.voters': (v) => expect(v.voters, isEmpty),
        });
      });

      test('optional user fields absent', () async {
        final raw = withDatastoreContext({
          'users': [
            {
              'id': '80351110224678912',
              'username': 'nelly',
              'discriminator': '0',
            },
          ],
        });

        await expectRoundTrip<PollAnswerVote>(serializer, raw, {
          'PollAnswerVote.voters': (v) {
            expect(v.voters.single.bot, isNull);
            expect(v.voters.single.assets.avatar, isNull);
          },
        });
      });
    });
  });
}
