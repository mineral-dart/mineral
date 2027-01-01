import 'package:mineral/api.dart';

import 'member_join.dart';
import 'ready.dart';

final class WelcomeProvider(final Client _client) extends Provider {
  this {
    _client
      ..register<Ready>(Ready.new)
      ..register<MemberJoin>(MemberJoin.new);
  }
}
