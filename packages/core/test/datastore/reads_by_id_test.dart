import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:test/test.dart';

import '../helpers/fake_http_client.dart';
import '../packets/helpers/packet_harness.dart';

const _id = '100000000000000001';
const _other = '100000000000000002';

typedef _Read = Future<Object?> Function(DataStoreContract rest);

final _reads = <String, _Read>{
  'applicationEmoji': (rest) => rest.applicationEmoji.get(_id, _other),
  'ban': (rest) => rest.ban.get(_id, _other),
  'channel': (rest) => rest.channel.get<Channel>(_id),
  'emoji': (rest) => rest.emoji.get(_id, _other),
  'guild': (rest) => rest.guild.get(_id),
  'invite': (rest) => rest.invite.get('code'),
  'invite metadata': (rest) => rest.invite.getExtrasMetadata('code'),
  'member': (rest) => rest.member.get(_id, _other),
  'message': (rest) => rest.message.get<BaseMessage>(_id, _other),
  'role': (rest) => rest.role.get(_id, _other),
  'rule': (rest) => rest.rules.get(_id, _other),
  'scheduled event': (rest) => rest.scheduledEvent.get(_id, _other),
  'soundboard sound': (rest) => rest.soundboard.get(_id, _other),
  'stage instance': (rest) => rest.stageInstance.get(_id),
  'sticker': (rest) => rest.sticker.get(_id, _other),
  'subscription': (rest) => rest.monetization.getSubscription(_id, _other),
  'template': (rest) => rest.template.getByCode('code'),
  'user': (rest) => rest.user.get(_id),
  'voice state': (rest) => rest.member.getVoiceState(_id, _other),
  'webhook': (rest) => rest.webhook.get(_id),
  'webhook with a token': (rest) => rest.webhook.getWithToken(_id, 'token'),
  'webhook message': (rest) =>
      rest.webhook.getMessage(id: _id, token: 'token', messageId: _other),
};

DataStoreContract _answering(int status) =>
    PacketHarness(http: FakeHttpClient(const [], (_) => status)).dataStore;

void main() {
  for (final MapEntry(key: name, value: read) in _reads.entries) {
    test('$name: an unknown id gives null', () async {
      expect(await read(_answering(404)), isNull);
    });

    test('$name: another error is thrown', () async {
      await expectLater(
        read(_answering(403)),
        throwsA(
          isA<HttpStatusException>().having(
            (error) => error.statusCode,
            'statusCode',
            403,
          ),
        ),
      );
    });
  }

  test('getOrFail names the missing guild', () async {
    await expectLater(
      _answering(404).guild.getOrFail(_id),
      throwsA(
        isA<EntityNotFoundException>()
            .having((error) => error.entity, 'entity', 'guild')
            .having((error) => error.id, 'id', _id),
      ),
    );
  });
}
