import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/image_asset.dart';

final class MemberAssets({
  required final ImageAsset? avatar,
  required final ImageAsset? avatarDecoration,
  required final ImageAsset? banner,
}) with ValueEquality {
  @override
  List<Object?> get values => [avatar, avatarDecoration, banner];
}
