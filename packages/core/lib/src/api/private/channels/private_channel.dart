import 'package:mineral/api.dart';

final class PrivateChannel(final ChannelProperties _properties)
    extends Channel
    implements MessageChannel {
  @override
  late final MessageManager<PrivateMessage> messages;
  late final ChannelMethods methods;

  @override
  List<Object?> get values => _properties.values;

  @override
  Snowflake get id => _properties.id;

  @override
  ChannelType get type => _properties.type;

  String get name =>
      _properties.name ?? recipients.map((e) => e.username).join(', ');

  String get description => _properties.description!;

  int get messageCount => _properties.messageCount!;

  int get userCount => recipients.length;

  List<User> get recipients => _properties.recipients;

  this {
    messages = MessageManager(_properties.id, ctx: _properties.ctx);
    methods = ChannelMethods(null, _properties.id, ctx: _properties.ctx);
  }

  /// Sends a message in this private channel.
  /// ```dart
  /// await channel.send(MessageBuilder.text('Hello'));
  /// ```
  @override
  Future<T> send<T extends Message>(MessageBuilder builder) =>
      methods.send<T>(builder: builder);
}
