import 'package:collection/collection.dart';
import 'package:mineral/api.dart';
import 'package:mineral/src/domains/common/utils/utils.dart';

/// Turns the `components` of a Discord message payload into the component
/// classes [MessageBuilder] builds.
///
/// Never throws on a payload: a component of an unknown type, or one whose
/// fields do not fit its class, becomes an [UnknownComponent].
final class MessageComponentParser {
  const MessageComponentParser._();

  static List<MessageComponent> parseAll(Object? raw) {
    if (raw is! List) {
      return const [];
    }

    return List.unmodifiable([
      for (final element in raw)
        if (element is Map<String, dynamic>) parse(element),
    ]);
  }

  static MessageComponent parse(Map<String, dynamic> json) {
    final type = findInEnum(
      ComponentType.values,
      _int(json['type']),
      orElse: ComponentType.unknown,
    );

    final component = switch (type) {
      ComponentType.actionRow => ActionRow(
        components: parseAll(json['components']),
      ),
      ComponentType.button => _button(json),
      ComponentType.textSelectMenu ||
      ComponentType.userSelectMenu ||
      ComponentType.roleSelectMenu ||
      ComponentType.mentionableSelectMenu ||
      ComponentType.channelSelectMenu => _selectMenu(type, json),
      ComponentType.section => _section(json),
      ComponentType.textDisplay => _textDisplay(json),
      ComponentType.thumbnail => _thumbnail(json),
      ComponentType.mediaGallery => _mediaGallery(json),
      ComponentType.file => _file(json),
      ComponentType.separator => _separator(json),
      ComponentType.container => _container(json),
      ComponentType.collapsible => _collapsible(json),
      ComponentType.overflowMenu => _overflowMenu(json),
      _ => null,
    };

    return component ?? UnknownComponent(json);
  }

  static Button? _button(Map<String, dynamic> json) {
    final style = findInEnum(
      ButtonType.values,
      _int(json['style']),
      orElse: ButtonType.unknown,
    );
    if (style != ButtonType.unknown) {
      return Button(
        type: style,
        customId: _string(json['custom_id']),
        label: _string(json['label']),
        url: _string(json['url']),
        skuId: _string(json['sku_id']),
        emoji: _emoji(json['emoji']),
        disabled: _bool(json['disabled']),
      );
    }
    return null;
  }

  static SelectMenu? _selectMenu(
    ComponentType type,
    Map<String, dynamic> json,
  ) {
    if (json['custom_id'] case final String customId) {
      final placeholder = _string(json['placeholder']);
      final minValues = _int(json['min_values']);
      final maxValues = _int(json['max_values']);
      final disabled = _bool(json['disabled']);
      final defaults = [
        for (final value in _list(json['default_values']))
          if (value is Map && value['id'] is String)
            (id: Snowflake.parse(value['id']), type: _string(value['type'])),
      ];

      final channelTypes = [
        for (final value in _list(json['channel_types']))
          if (value is int)
            findInEnum(ChannelType.values, value, orElse: ChannelType.unknown),
      ];
      if (channelTypes.contains(ChannelType.unknown)) {
        return null;
      }

      if (type == ComponentType.mentionableSelectMenu) {
        return SelectMenu.mentionable(
          customId,
          placeholder: placeholder,
          minValues: minValues,
          maxValues: maxValues,
          disabled: disabled,
          defaultUsers: [
            for (final d in defaults)
              if (d.type == 'user') d.id,
          ],
          defaultRoles: [
            for (final d in defaults)
              if (d.type == 'role') d.id,
          ],
        );
      }

      return SelectMenu<String>(
        type,
        customId,
        placeholder: placeholder,
        minValues: minValues,
        maxValues: maxValues,
        disabled: disabled,
        options: [
          for (final option in _list(json['options']))
            if (option is Map &&
                option['label'] is String &&
                option['value'] is String)
              SelectMenuOption<String>(
                label: option['label'] as String,
                value: option['value'] as String,
                description: _string(option['description']),
                emoji: _emoji(option['emoji']),
                isDefault: _bool(option['default']) ?? false,
              ),
        ],
        defaultValues: [for (final d in defaults) d.id],
        channelTypes: channelTypes,
      );
    }
    return null;
  }

  static Section? _section(Map<String, dynamic> json) {
    final builder = MessageBuilder.fromComponents(parseAll(json['components']));
    final accessory = json['accessory'];
    if (accessory == null) {
      return Section(builder: builder);
    }
    if (accessory is! Map<String, dynamic>) {
      return null;
    }

    return switch (parse(accessory)) {
      final Button button => Section(builder: builder, button: button),
      final Thumbnail thumbnail => Section(
        builder: builder,
        thumbnail: thumbnail,
      ),
      final OverflowMenu menu => Section(builder: builder, overflowMenu: menu),
      _ => null,
    };
  }

  static TextDisplay? _textDisplay(Map<String, dynamic> json) {
    if (json['content'] case final String content) {
      return TextDisplay(content);
    }
    return null;
  }

  static Thumbnail? _thumbnail(Map<String, dynamic> json) {
    final size = ThumbnailSize.values.firstWhereOrNull(
      (e) => e.value == (json['size'] ?? 0),
    );
    final media = _mediaItem(json['media'], json);
    if (size == null || media == null) {
      return null;
    }
    return Thumbnail(media, size: size);
  }

  static MediaGallery? _mediaGallery(Map<String, dynamic> json) {
    final items = [
      for (final item in _list(json['items']))
        if (item is Map) _mediaItem(item['media'], item),
    ];
    if (items.isEmpty || items.length > 10 || items.contains(null)) {
      return null;
    }
    return MediaGallery(items: items.cast<MediaItem>());
  }

  static AttachedFile? _file(Map<String, dynamic> json) {
    final media = _mediaItem(json['file'], json);
    return media == null ? null : AttachedFile(media);
  }

  static Separator _separator(Map<String, dynamic> json) {
    final spacing = json['spacing'] == SeparatorSize.large.value
        ? SeparatorSize.large
        : SeparatorSize.small;
    return Separator(_bool(json['divider']) ?? true, spacing);
  }

  static Container _container(Map<String, dynamic> json) {
    final color = json['accent_color'];
    return Container(
      color is int ? Color.of(color) : null,
      _bool(json['spoiler']),
      MessageBuilder.fromComponents(parseAll(json['components'])),
    );
  }

  static Collapsible? _collapsible(Map<String, dynamic> json) {
    final items = [
      for (final item in _list(json['items']))
        if (item is Map<String, dynamic>) _collapsibleItem(item),
    ];
    if (items.isEmpty || items.length > 10 || items.contains(null)) {
      return null;
    }
    return Collapsible(items.cast<CollapsibleItem>());
  }

  static CollapsibleItem? _collapsibleItem(Map<String, dynamic> json) {
    final label = _string(json['label']);
    final description = _text(json['description']);
    if (!_fits(label, 100) || !_fits(description ?? '-', 100)) {
      return null;
    }
    return CollapsibleItem(
      label: label!,
      description: description,
      isExpanded: _bool(json['expanded']) ?? false,
      builder: MessageBuilder.fromComponents(parseAll(json['components'])),
    );
  }

  static OverflowMenu? _overflowMenu(Map<String, dynamic> json) {
    final groups = <OverflowMenuGroup>[];
    var count = 0;
    for (final group in _list(json['groups']).whereType<Map>()) {
      final label = _text(group['label']);
      final items = [
        for (final item in _list(group['components']))
          if (item is Map<String, dynamic>) _menuActionItem(item),
      ];
      count += items.length;
      if (items.isEmpty || items.contains(null) || !_fits(label ?? '-', 80)) {
        return null;
      }
      groups.add(OverflowMenuGroup(items.cast<MenuActionItem>(), label: label));
    }
    return count == 0 || count > 8 ? null : OverflowMenu.groups(groups);
  }

  static MenuActionItem? _menuActionItem(Map<String, dynamic> json) {
    final style = json['style'] ?? MenuActionStyle.normal.value;
    final label = _string(json['label']);
    final description = _text(json['description']);
    final emoji = _emoji(json['emoji']);
    final isDisabled = _bool(json['disabled']) ?? false;
    if (json['type'] != ComponentType.menuActionItem.value ||
        !_fits(label, 80) ||
        !_fits(description ?? '-', 100)) {
      return null;
    }

    if (style == MenuActionStyle.link.value) {
      final url = _string(json['url']);
      if (!_fits(url, 512)) {
        return null;
      }
      return MenuActionItem.link(
        url!,
        label: label!,
        description: description,
        emoji: emoji,
        isDisabled: isDisabled,
      );
    }

    final customId = _string(json['custom_id']);
    if (!_fits(customId, 100)) {
      return null;
    }
    final create = switch (style) {
      1 => MenuActionItem.new,
      2 => MenuActionItem.danger,
      _ => null,
    };
    return create?.call(
      customId!,
      label: label!,
      description: description,
      emoji: emoji,
      isDisabled: isDisabled,
    );
  }

  static MediaItem? _mediaItem(Object? media, Map<dynamic, dynamic> holder) {
    if (media is! Map || media['url'] is! String) {
      return null;
    }

    return MediaItem.fromNetwork(
      media['url'] as String,
      proxyUrl: _string(media['proxy_url']),
      height: _int(media['height']),
      width: _int(media['width']),
      contentType: _string(media['content_type']),
      description: _string(holder['description']),
      spoiler: _bool(holder['spoiler']),
    );
  }

  static PartialEmoji? _emoji(Object? raw) {
    if (raw is! Map) {
      return null;
    }
    final id = raw['id'];
    return PartialEmoji(
      id is String ? Snowflake.parse(id) : null,
      _string(raw['name']) ?? '',
      _bool(raw['animated']) ?? false,
    );
  }

  static String? _string(Object? value) => value is String ? value : null;

  static String? _text(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  static bool _fits(String? value, int max) =>
      value != null && value.isNotEmpty && value.length <= max;

  static int? _int(Object? value) => value is int ? value : null;

  static bool? _bool(Object? value) => value is bool ? value : null;

  static List<dynamic> _list(Object? value) =>
      value is List<dynamic> ? value : const [];
}
