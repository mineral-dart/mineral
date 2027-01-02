import 'package:mineral/api.dart';

final class PrivateGroupChannel(final ChannelProperties _properties)
    extends Channel {
  late final MessageManager<PrivateMessage> messages;

  @override
  List<Object?> get values => _properties.values;

  @override
  Snowflake get id => _properties.id;

  @override
  ChannelType get type => _properties.type;

  List<User> get users => _properties.recipients;

  this {
    messages = MessageManager(_properties.id, ctx: _properties.ctx);
  }
}
