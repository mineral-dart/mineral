import 'dart:async';

import 'package:mineral/src/api/common/commands/command_choice_option.dart';
import 'package:mineral/src/api/common/commands/command_option_type.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/api/common/types/channel_type.dart';
import 'package:mineral/src/domains/commands/contexts/autocomplete_context.dart';

/// Handler signature for autocomplete options.
typedef AutocompleteHandler = FutureOr<List<Choice>> Function(
  AutocompleteContext ctx,
);

abstract interface class CommandOption {
  String get name;

  String get description;

  CommandOptionType get type;

  bool get isRequired;

  List<ChannelType>? get channelTypes;

  Map<String, dynamic> toJson();
}

final class Option implements CommandOption {
  @override
  final String name;

  @override
  final String description;

  @override
  final bool isRequired;

  @override
  final CommandOptionType type;

  @override
  final List<ChannelType>? channelTypes;

  final bool autocomplete;

  /// The file types an attachment option is restricted to, if any.
  final List<String>? fileTypes;

  final AutocompleteHandler? onAutocomplete;

  /// Localized option names, keyed by [Lang].
  final Map<Lang, String>? nameLocalizations;

  /// Localized option descriptions, keyed by [Lang].
  final Map<Lang, String>? descriptionLocalizations;

  const Option._(
    this.name,
    this.description,
    this.type,
    this.channelTypes,
    this.isRequired, {
    this.autocomplete = false,
    this.fileTypes,
    this.onAutocomplete,
    this.nameLocalizations,
    this.descriptionLocalizations,
  });

  @override
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'description': description,
      'type': type.value,
      'required': isRequired,
      'channel_types': channelTypes?.map((e) => e.value).toList(),
      if (nameLocalizations != null)
        'name_localizations': {
          for (final e in nameLocalizations!.entries) e.key.uid: e.value,
        },
      if (descriptionLocalizations != null)
        'description_localizations': {
          for (final e in descriptionLocalizations!.entries) e.key.uid: e.value,
        },
      if (autocomplete) 'autocomplete': true,
      if (fileTypes != null) 'file_types': fileTypes,
    };
  }

  factory Option.string({
    required String name,
    required String description,
    bool required = false,
    bool autocomplete = false,
    AutocompleteHandler? onAutocomplete,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) {
    if (autocomplete && onAutocomplete == null) {
      throw ArgumentError(
        'Option "$name": onAutocomplete handler is required when autocomplete is true',
      );
    }
    return Option._(
      name,
      description,
      CommandOptionType.string,
      null,
      required,
      autocomplete: autocomplete,
      onAutocomplete: onAutocomplete,
      nameLocalizations: nameLocalizations,
      descriptionLocalizations: descriptionLocalizations,
    );
  }

  factory Option.integer({
    required String name,
    required String description,
    bool required = false,
    bool autocomplete = false,
    AutocompleteHandler? onAutocomplete,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) {
    if (autocomplete && onAutocomplete == null) {
      throw ArgumentError(
        'Option "$name": onAutocomplete handler is required when autocomplete is true',
      );
    }
    return Option._(
      name,
      description,
      CommandOptionType.integer,
      null,
      required,
      autocomplete: autocomplete,
      onAutocomplete: onAutocomplete,
      nameLocalizations: nameLocalizations,
      descriptionLocalizations: descriptionLocalizations,
    );
  }

  factory Option.double({
    required String name,
    required String description,
    bool required = false,
    bool autocomplete = false,
    AutocompleteHandler? onAutocomplete,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) {
    if (autocomplete && onAutocomplete == null) {
      throw ArgumentError(
        'Option "$name": onAutocomplete handler is required when autocomplete is true',
      );
    }
    return Option._(
      name,
      description,
      CommandOptionType.double,
      null,
      required,
      autocomplete: autocomplete,
      onAutocomplete: onAutocomplete,
      nameLocalizations: nameLocalizations,
      descriptionLocalizations: descriptionLocalizations,
    );
  }

  factory Option.boolean({
    required String name,
    required String description,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => Option._(
    name,
    description,
    CommandOptionType.boolean,
    null,
    required,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  factory Option.user({
    required String name,
    required String description,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => Option._(
    name,
    description,
    CommandOptionType.user,
    null,
    required,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  factory Option.channel({
    required String name,
    required String description,
    List<ChannelType> channels = const [],
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => Option._(
    name,
    description,
    CommandOptionType.channel,
    channels,
    required,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  factory Option.role({
    required String name,
    required String description,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => Option._(
    name,
    description,
    CommandOptionType.role,
    null,
    required,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  factory Option.mentionable({
    required String name,
    required String description,
    bool required = false,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) => Option._(
    name,
    description,
    CommandOptionType.mentionable,
    null,
    required,
    nameLocalizations: nameLocalizations,
    descriptionLocalizations: descriptionLocalizations,
  );

  /// Creates an attachment option, optionally restricted to [fileTypes].
  ///
  /// Each entry is `image`, `video`, `audio` or a dot-prefixed extension, with
  /// at most 10 entries. Throws an [ArgumentError] otherwise.
  factory Option.attachment({
    required String name,
    required String description,
    bool required = false,
    List<String>? fileTypes,
    Map<Lang, String>? nameLocalizations,
    Map<Lang, String>? descriptionLocalizations,
  }) {
    if (fileTypes != null) {
      if (fileTypes.length > 10) {
        throw ArgumentError(
          'Option "$name": fileTypes accepts at most 10 entries',
        );
      }
      for (final type in fileTypes) {
        final isGroup = type == 'image' || type == 'video' || type == 'audio';
        final isExtension = type.length > 1 && type.startsWith('.');
        if (!isGroup && !isExtension) {
          throw ArgumentError(
            'Option "$name": invalid file type "$type", expected image, '
            'video, audio or a dot-prefixed extension',
          );
        }
      }
    }
    return Option._(
      name,
      description,
      CommandOptionType.attachment,
      null,
      required,
      fileTypes: fileTypes == null ? null : List.unmodifiable(fileTypes),
      nameLocalizations: nameLocalizations,
      descriptionLocalizations: descriptionLocalizations,
    );
  }
}
