import 'package:mineral/api.dart';

final class SelectMenu<T> implements MessageComponent, ModalComponent {
  final ComponentType _type;
  final String _customId;

  String? _placeholder;
  int? _minLength;
  int? _maxLength;
  int? _minValues;
  int? _maxValues;
  bool? _disabled;

  final List<SelectMenuOption<T>> _options;
  final List<Snowflake> _defaultValues;
  final List<({Snowflake id, String type})> _typedDefaultValues;
  final List<ChannelType> _channelTypes;

  SelectMenu(
    this._type,
    this._customId, {
    String? placeholder,
    int? minLength,
    int? maxLength,
    int? minValues,
    int? maxValues,
    bool? disabled,
    List<SelectMenuOption<T>>? options,
    List<Snowflake>? defaultValues,
    List<ChannelType>? channelTypes,
  }) : _placeholder = placeholder,
       _minLength = minLength,
       _maxLength = maxLength,
       _minValues = minValues,
       _maxValues = maxValues,
       _disabled = disabled,
       _options = options ?? [],
       _defaultValues = defaultValues ?? [],
       _typedDefaultValues = const [],
       _channelTypes = channelTypes ?? [];

  SelectMenu._mentionable(
    this._customId, {
    required List<Snowflake> defaultValues,
    required List<({Snowflake id, String type})> typedDefaultValues,
    String? placeholder,
    int? minValues,
    int? maxValues,
    bool? disabled,
  }) : _type = ComponentType.mentionableSelectMenu,
       _placeholder = placeholder,
       _minValues = minValues,
       _maxValues = maxValues,
       _disabled = disabled,
       _options = [],
       _defaultValues = defaultValues,
       _typedDefaultValues = typedDefaultValues,
       _channelTypes = [];

  /// The kind of select menu.
  ComponentType get type => _type;

  /// The custom id sent back on selection.
  String get customId => _customId;

  /// The placeholder text shown when nothing is selected.
  String? get placeholder => _placeholder;

  /// The minimum number of values to select.
  int? get minValues => _minValues;

  /// The maximum number of values to select.
  int? get maxValues => _maxValues;

  /// Whether the select menu is disabled.
  bool? get disabled => _disabled;

  /// The options of a text select menu.
  List<SelectMenuOption<T>> get options => List.unmodifiable(_options);

  /// The ids selected by default, whatever their kind.
  List<Snowflake> get defaultValues => List.unmodifiable([
    ..._defaultValues,
    ..._typedDefaultValues.map((e) => e.id),
  ]);

  /// The channel types a channel select menu accepts.
  List<ChannelType> get channelTypes => List.unmodifiable(_channelTypes);

  static SelectMenu text(
    String customId,
    List<SelectMenuOption<String>> options, {
    String? placeholder,
    int? minValues,
    int? maxValues,
    bool? disabled,
  }) => SelectMenu(
    ComponentType.textSelectMenu,
    customId,
    placeholder: placeholder,
    minValues: minValues,
    maxValues: maxValues,
    disabled: disabled,
    options: options,
  );

  static SelectMenu channel(
    String customId, {
    String? placeholder,
    int? minValues,
    int? maxValues,
    bool? disabled,
    List<Snowflake> defaultValues = const [],
    List<ChannelType> channelTypes = const [],
  }) => SelectMenu<String>(
    ComponentType.channelSelectMenu,
    customId,
    placeholder: placeholder,
    minValues: minValues,
    maxValues: maxValues,
    disabled: disabled,
    defaultValues: defaultValues,
    channelTypes: channelTypes,
  );

  factory SelectMenu.user(
    String customId, {
    String? placeholder,
    int? minValues,
    int? maxValues,
    bool? disabled,
    List<Snowflake> defaultValues = const [],
  }) => SelectMenu(
    ComponentType.userSelectMenu,
    customId,
    placeholder: placeholder,
    minValues: minValues,
    maxValues: maxValues,
    disabled: disabled,
    defaultValues: defaultValues,
  );

  factory SelectMenu.role(
    String customId, {
    String? placeholder,
    int? minValues,
    int? maxValues,
    bool? disabled,
    List<Snowflake> defaultValues = const [],
  }) => SelectMenu(
    ComponentType.roleSelectMenu,
    customId,
    placeholder: placeholder,
    minValues: minValues,
    maxValues: maxValues,
    disabled: disabled,
    defaultValues: defaultValues,
  );

  /// Creates a mentionable select menu.
  ///
  /// Discord requires each default value of a mentionable menu to be typed,
  /// so use [defaultUsers] and [defaultRoles]. Passing [defaultValues] is
  /// rejected with an [InvalidComponentException] when the menu is serialized.
  factory SelectMenu.mentionable(
    String customId, {
    String? placeholder,
    int? minValues,
    int? maxValues,
    bool? disabled,
    List<Snowflake> defaultValues = const [],
    List<Snowflake> defaultUsers = const [],
    List<Snowflake> defaultRoles = const [],
  }) => SelectMenu._mentionable(
    customId,
    placeholder: placeholder,
    minValues: minValues,
    maxValues: maxValues,
    disabled: disabled,
    defaultValues: defaultValues,
    typedDefaultValues: [
      for (final id in defaultUsers) (id: id, type: 'user'),
      for (final id in defaultRoles) (id: id, type: 'role'),
    ],
  );

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': _type.value,
      'custom_id': _customId,
      if (_placeholder != null) 'placeholder': _placeholder,
      if (_disabled != null) 'disabled': _disabled,
      if (_minValues != null) 'min_values': _minValues,
      if (_maxValues != null) 'max_values': _maxValues,
      if (_minLength != null) 'min_length': _minLength,
      if (_maxLength != null) 'max_length': _maxLength,
      if (_options.isNotEmpty)
        'options': _options.map((e) => e.toJson()).toList(),
      if (_channelTypes.isNotEmpty)
        'channel_types': _channelTypes.map((e) => e.value).toList(),
      if (_defaultValues.isNotEmpty || _typedDefaultValues.isNotEmpty)
        'default_values': [
          ..._defaultValues.map(
            (e) => {
              'id': e.value,
              'type': switch (_type) {
                ComponentType.userSelectMenu => 'user',
                ComponentType.roleSelectMenu => 'role',
                ComponentType.channelSelectMenu => 'channel',
                ComponentType.mentionableSelectMenu =>
                  throw InvalidComponentException(
                    'A mentionable select menu needs typed default values: '
                    'use defaultUsers and defaultRoles instead of '
                    'defaultValues',
                  ),
                _ => throw InvalidComponentException(
                  'Invalid select menu type',
                ),
              },
            },
          ),
          ..._typedDefaultValues.map((e) => {'id': e.id.value, 'type': e.type}),
        ],
    };
  }
}

final class SelectMenuOption<T> {
  final String label;
  final String? description;
  final T value;
  final PartialEmoji? emoji;
  final bool? isDefault;

  SelectMenuOption({
    required this.label,
    required this.value,
    this.description,
    this.emoji,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      'value': value,
      'description': description,
      if (emoji != null)
        'emoji': {
          'name': emoji?.name,
          'id': emoji?.id,
          'animated': emoji?.animated,
        },
      'default': isDefault,
    };
  }
}
