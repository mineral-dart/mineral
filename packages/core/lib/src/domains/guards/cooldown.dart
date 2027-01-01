import 'package:mineral/src/api/common/components/builder/message_builder.dart';
import 'package:mineral/src/domains/guards/guard.dart';
import 'package:mineral/src/domains/guards/guarded_interaction.dart';

/// Who shares a [Cooldown].
enum CooldownScope {
  /// Each user has their own.
  user,

  /// The users of a channel share one.
  channel,

  /// The members of a guild share one. In a direct message, it applies to the
  /// channel.
  guild,
}

/// Lets an interaction through once per [duration].
///
/// The time starts when the guard lets the interaction through: put it after
/// the other guards, so that a refusal does not start it. Every command given
/// the same instance shares its time.
///
/// It is kept in memory, and starts again from zero with the bot.
/// ```dart
/// command.addGuard(Cooldown(Duration(minutes: 5)));
/// ```
final class Cooldown implements Guard {
  final Duration duration;
  final CooldownScope per;

  final MessageBuilder Function(
    GuardedInteraction interaction,
    DateTime availableAt,
  )
  _refusal;

  final Map<String, DateTime> _ends = {};
  DateTime? _nextSweep;

  /// [refusal] builds the message shown before the end of the cooldown, by
  /// default a sentence in English.
  Cooldown(
    this.duration, {
    this.per = CooldownScope.user,
    MessageBuilder Function(
      GuardedInteraction interaction,
      DateTime availableAt,
    )?
    refusal,
  }) : _refusal = refusal ?? _defaultRefusal;

  @override
  MessageBuilder? check(GuardedInteraction interaction) {
    if (interaction.isAutocomplete) {
      return null;
    }

    final now = DateTime.now();
    _sweep(now);

    final key = switch (per) {
      CooldownScope.user => interaction.userId.value,
      CooldownScope.channel => '${interaction.channelId}',
      CooldownScope.guild => '${interaction.guildId ?? interaction.channelId}',
    };

    final end = _ends[key];
    if (end != null && now.isBefore(end)) {
      return _refusal(interaction, end);
    }

    _ends[key] = now.add(duration);
    return null;
  }

  void _sweep(DateTime now) {
    final next = _nextSweep;
    if (next != null && now.isBefore(next)) {
      return;
    }
    _ends.removeWhere((_, end) => !now.isBefore(end));
    _nextSweep = now.add(duration);
  }

  static MessageBuilder _defaultRefusal(
    GuardedInteraction _,
    DateTime availableAt,
  ) {
    final seconds = (availableAt.millisecondsSinceEpoch / 1000).ceil();
    return MessageBuilder.text('You can do this again <t:$seconds:R>.');
  }
}
