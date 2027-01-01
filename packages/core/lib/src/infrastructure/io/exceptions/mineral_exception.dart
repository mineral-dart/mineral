/// Root of the Mineral exception hierarchy.
///
/// Sealed so that every catch site can exhaustively switch on
/// [RecoverableMineralException] vs [FatalMineralException].
sealed class MineralException(final String message) implements Exception {
  @override
  String toString() => '$runtimeType: $message';
}

/// An exception the bot can catch, log, and potentially recover from.
///
/// Examples: invalid command definition, serialisation failure for a single
/// event, unknown service binding.
abstract class RecoverableMineralException(super.message)
    extends MineralException;

/// An exception that indicates the bot cannot continue running.
///
/// Examples: invalid bot token, Discord gateway permanently closed the
/// connection.
abstract class FatalMineralException(super.message) extends MineralException;
