import 'package:mineral/api.dart';

class PublicThreadChannel(super.properties, super.metadata)
    extends ThreadChannel
    with
        GuildChannelEdits<PublicThreadChannel>,
        ThreadEdits<PublicThreadChannel>;
