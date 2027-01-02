import 'package:mineral/api.dart';

class PrivateThreadChannel(super.properties, super.metadata)
    extends ThreadChannel
    with
        GuildChannelEdits<PrivateThreadChannel>,
        ThreadEdits<PrivateThreadChannel>;
