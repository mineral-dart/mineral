import 'package:mineral/api.dart';

import 'search_command.dart';

final class SearchProvider(final Client _client) extends Provider {
  this {
    _client.register<SearchCommand>(SearchCommand.new);
  }
}
