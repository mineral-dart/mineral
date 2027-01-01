import 'package:mineral/src/api/common/commands/command_option.dart';
import 'package:mineral/src/api/common/commands/command_option_type.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';

final class const ChoiceOption._(
  @override final String name,
  @override final String description,
  @override final CommandOptionType type,
  @override final bool isRequired,
  @override final List<ChannelType>? channelTypes,
  final List<Choice> choices, {

  /// Localized option names, keyed by [Lang].
  final Map<Lang, String>? nameLocalizations,

  /// Localized option descriptions, keyed by [Lang].
  final Map<Lang, String>? descriptionLocalizations,
}) implements CommandOption {
  @override
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'type': type.value,
      'required': isRequired,
      if (nameLocalizations != null)
        'name_localizations': {
          for (final e in nameLocalizations!.entries) e.key.uid: e.value,
        },
      if (descriptionLocalizations != null)
        'description_localizations': {
          for (final e in descriptionLocalizations!.entries) e.key.uid: e.value,
        },
      'choices': choices
          .map((e) => {'name': e.name, 'value': e.value})
          .toList(),
    };
  }

  factory string({
    required String name,
    required String description,
    required List<Choice<String>> choices,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => ChoiceOption._(
    name,
    description,
    CommandOptionType.string,
    required,
    null,
    choices,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  factory integer({
    required String name,
    required String description,
    required List<Choice<int>> choices,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => ChoiceOption._(
    name,
    description,
    CommandOptionType.integer,
    required,
    null,
    choices,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  factory double({
    required String name,
    required String description,
    required List<Choice<double>> choices,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => ChoiceOption._(
    name,
    description,
    CommandOptionType.double,
    required,
    null,
    choices,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );
}

final class const Choice<T>(final String name, final T value);
