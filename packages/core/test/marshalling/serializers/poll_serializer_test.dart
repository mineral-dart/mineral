import 'package:mineral/src/api/common/polls/poll.dart';
import 'package:mineral/src/api/common/polls/poll_layout.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/infrastructure/internals/marshaller/serializers/poll_serializer.dart';
import 'package:test/test.dart';

import '../../helpers/fake_cache_provider.dart';
import '../../helpers/fake_marshaller.dart';
import '../../helpers/serializer_round_trip.dart';

void main() {
  group('PollSerializer', () {
    late PollSerializer serializer;
    late FakeCacheProvider cache;

    setUp(() {
      cache = FakeCacheProvider();
      serializer = PollSerializer(FakeMarshaller(cache: cache));
    });

    Map<String, dynamic> serializePayload() => {
      'message_id': '777888999',
      'question_text': 'What is your favorite color?',
      'answers': [
        {'text': 'Red', 'emoji': null},
        {'text': 'Blue', 'emoji': null},
      ],
      'expiry': null,
      'allow_multiselect': false,
      'layout_type': 1,
    };

    Map<String, dynamic> rawDiscordPayload() => {
      'message_id': '777888999',
      'question': {'text': 'What is your favorite color?'},
      'answers': [
        {
          'answer_id': 1,
          'poll_media': {'text': 'Red'},
        },
        {
          'answer_id': 2,
          'poll_media': {'text': 'Blue'},
        },
      ],
      'expiry': null,
      'allow_multiselect': false,
      'layout_type': 1,
    };

    group('serialize()', () {
      test('maps question correctly', () {
        final poll = serializer.serialize(serializePayload());

        expect(poll, isA<Poll>());
        expect(poll.question.content, equals('What is your favorite color?'));
      });

      test('maps answers list', () {
        final poll = serializer.serialize(serializePayload());

        expect(poll.answers, hasLength(2));
        expect(poll.answers[0].content, equals('Red'));
        expect(poll.answers[1].content, equals('Blue'));
      });

      test('maps messageId', () {
        final poll = serializer.serialize(serializePayload());

        expect(poll.messageId, equals(Snowflake('777888999')));
      });

      test('handles null expiry', () {
        final poll = serializer.serialize(serializePayload());

        expect(poll.expireAt, isNull);
      });

      test('maps allow_multiselect', () {
        final poll = serializer.serialize(serializePayload());

        expect(poll.isAllowMultiple, isFalse);
      });

      test('resolves PollLayout.initial for layout_type 1', () {
        final poll = serializer.serialize(serializePayload());

        expect(poll.layout, equals(PollLayout.initial));
      });
    });

    group('deserialize()', () {
      test('produces map with expected keys', () {
        final poll = serializer.serialize(serializePayload());
        final result = serializer.deserialize(poll);

        expect(result['question_text'], equals('What is your favorite color?'));
        expect(result['allow_multiselect'], isFalse);
        expect(result['layout_type'], equals(PollLayout.initial.value));
      });

      test('question is serialized via toJson', () {
        final poll = serializer.serialize(serializePayload());
        final result = serializer.deserialize(poll);

        expect(result['question'], isA<Map>());
        expect(
          result['question']['text'],
          equals('What is your favorite color?'),
        );
      });

      test('answers are serialized as list', () {
        final poll = serializer.serialize(serializePayload());
        final result = serializer.deserialize(poll);

        expect(result['answers'], isA<List>());
        expect(result['answers'], hasLength(2));
      });
    });

    group('deserialize() duration', () {
      test('sends the expiry as integer hours under duration', () {
        final poll = serializer.serialize({
          ...serializePayload(),
          'expiry': DateTime.now()
              .add(const Duration(hours: 48, minutes: 5))
              .toUtc()
              .toIso8601String(),
        });
        final result = serializer.deserialize(poll);

        expect(result['duration'], equals(48));
        expect(result.containsKey('expiry'), isFalse);
      });

      test('omits duration when the poll has no expiry', () {
        final poll = serializer.serialize(serializePayload());
        final result = serializer.deserialize(poll);

        expect(result.containsKey('duration'), isFalse);
      });
    });

    group('normalize()', () {
      test('writes to cache with poll key', () async {
        await serializer.normalize(rawDiscordPayload());

        expect(cache.store.isNotEmpty, isTrue);
      });

      test('extracts question text from nested object', () async {
        final result = await serializer.normalize(rawDiscordPayload());

        expect(result['question_text'], equals('What is your favorite color?'));
      });
    });

    group('round-trip', () {
      test('serialize then deserialize preserves key data', () {
        final json = serializePayload();
        final poll = serializer.serialize(json);
        final result = serializer.deserialize(poll);

        expect(result['allow_multiselect'], equals(json['allow_multiselect']));
        expect(result['layout_type'], equals(json['layout_type']));
        expect(result['question_text'], equals(json['question_text']));
      });
    });
    group('round-trip (normalize -> serialize)', () {
      Map<String, dynamic> wirePoll() => {
        'question': {'text': 'Which language?'},
        'answers': [
          {
            'answer_id': 1,
            'poll_media': {
              'text': 'Dart',
              'emoji': {'id': null, 'name': '🎯'},
            },
          },
          {
            'answer_id': 2,
            'poll_media': {
              'text': 'Rust',
              'emoji': {'id': '41771983429993937', 'name': 'ferris'},
            },
          },
          {
            'answer_id': 3,
            'poll_media': {'text': 'Other'},
          },
        ],
        'expiry': DateTime.now()
            .add(const Duration(hours: 24))
            .toUtc()
            .toIso8601String(),
        'allow_multiselect': true,
        'layout_type': 1,
        'results': {'is_finalized': false, 'answer_counts': []},
      };

      test('every commonly present field survives', () async {
        await expectRoundTrip<Poll>(serializer, wirePoll(), {
          'Poll.question.content': (p) =>
              expect(p.question.content, 'Which language?'),
          'Poll.answers': (p) {
            expect(p.answers.map((a) => a.content), ['Dart', 'Rust', 'Other']);
          },
          'Poll.answers[0].emoji': (p) {
            expect(p.answers[0].emoji?.name, '🎯');
            expect(p.answers[0].emoji?.id, isNull);
          },
          'Poll.answers[1].emoji': (p) {
            expect(p.answers[1].emoji?.name, 'ferris');
            expect(p.answers[1].emoji?.id?.value, '41771983429993937');
          },
          'Poll.answers[2].emoji': (p) => expect(p.answers[2].emoji, isNull),
          'Poll.expireAt': (p) {
            expect(p.expireAt, isNotNull);
            expect(p.expireAt!.inHours, inInclusiveRange(22, 24));
          },
          'Poll.isAllowMultiple': (p) => expect(p.isAllowMultiple, isTrue),
          'Poll.layout': (p) => expect(p.layout, PollLayout.initial),
        });
      });

      test('message_id merged by the caller survives', () async {
        final raw = wirePoll()..['message_id'] = '777888999';

        await expectRoundTrip<Poll>(serializer, raw, {
          'Poll.messageId': (p) => expect(p.messageId?.value, '777888999'),
        });
      });

      test('poll object carries no message_id on the wire', () async {
        await expectRoundTrip<Poll>(serializer, wirePoll(), {
          'Poll.messageId': (p) => expect(p.messageId, isNull),
        });
      });

      test('optional poll fields absent', () async {
        final raw = wirePoll()
          ..['answers'] = [
            {
              'answer_id': 1,
              'poll_media': {'text': 'Dart'},
            },
          ];

        await expectRoundTripWithoutOptionals(serializer, raw, {
          'expiry',
          'results',
          'layout_type',
        });
      });

      test('absent expiry gives a poll that never expires', () async {
        final raw = wirePoll()..remove('expiry');

        await expectRoundTrip<Poll>(serializer, raw, {
          'Poll.expireAt': (p) => expect(p.expireAt, isNull),
        });
      });

      test('absent layout_type falls back to default layout', () async {
        final raw = wirePoll()..remove('layout_type');

        await expectRoundTrip<Poll>(serializer, raw, {
          'Poll.layout': (p) => expect(p.layout, PollLayout.initial),
        });
      });
    });
  });
}
