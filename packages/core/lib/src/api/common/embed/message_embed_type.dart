import 'package:mineral/src/api/common/types/enhanced_enum.dart';

enum MessageEmbedType implements EnhancedEnum<String> {
  rich('rich'),
  image('image'),
  video('video'),
  gifv('gifv'),
  article('article'),
  link('link'),
  audio('audio'),
  components('components'),
  unknown('unknown');

  @override
  final String value;

  const MessageEmbedType(this.value);
}
