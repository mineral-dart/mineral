import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/domains/components/buttons/button_context_base.dart';

final class PrivateButtonContext({
  required super.id,
  required super.applicationId,
  required super.token,
  required super.version,
  required super.customId,
  required final Snowflake? authorId,
  required super.channelId,
  required super.messageId,
  required super.ctx,
  super.details,
}) extends ButtonContextBase {
  DataStoreContract get _dataStore => ctx.datastore;

  Future<User> resolveAuthor({bool force = false}) async {
    final authorId = this.authorId;
    final author = authorId == null
        ? null
        : await _dataStore.user.get(authorId.value, force: force);
    return author ?? (throw EntityNotFoundException('user', authorId));
  }
}
