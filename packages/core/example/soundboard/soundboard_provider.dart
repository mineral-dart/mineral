import 'package:mineral/api.dart';

import 'sounds_command.dart';

final class SoundboardProvider(final Client _client) extends Provider {
  this {
    _client.register<SoundsCommand>(SoundsCommand.new);
  }
}
