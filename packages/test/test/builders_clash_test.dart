import 'package:mineral/api.dart';
import 'package:mineral_test/mineral_test.dart';
import 'package:test/test.dart';

void main() {
  test('the builders of mineral and mineral_test do not clash', () {
    final channel = ChannelBuilder.text()..setName('general');
    final member = MemberBuilder(nickname: 'Bob');
    final testChannel = TestChannelBuilder().withName('test').build();

    expect(channel, isA<ChannelBuilder>());
    expect(member.nickname, 'Bob');
    expect(testChannel, isNotNull);
  });
}
