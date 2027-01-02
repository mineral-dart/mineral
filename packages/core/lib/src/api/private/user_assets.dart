import 'package:mineral/src/api/common/image_asset.dart';
import 'package:mineral/src/api/common/value_equality.dart';

final class UserAssets({
  required final ImageAsset? avatar,
  required final ImageAsset? avatarDecoration,
  required final ImageAsset? banner,
}) with ValueEquality {
  @override
  List<Object?> get values => [avatar, avatarDecoration, banner];
}
