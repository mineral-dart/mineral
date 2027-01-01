import 'package:mineral/src/infrastructure/io/exceptions/mineral_exception.dart';

/// Discord does not know the entity, or no longer gives it to the bot.
///
/// The methods that return a nullable entity give `null` instead.
/// ```dart
/// try {
///   final author = await message.resolveMember();
/// } on EntityNotFoundException catch (error) {
///   logger.info('${error.entity} ${error.id} left the guild.');
/// }
/// ```
final class EntityNotFoundException(
  /// The kind of entity, for instance `member`.
  final String entity,
  final Object? id,
) extends RecoverableMineralException {
  this : super('Unable to resolve the $entity $id');
}
