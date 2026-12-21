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
    if (json['size'] case final Object size when size != 0) {
      return null;
    }
    final media = _mediaItem(json['media'], json);
    return media == null ? null : Thumbnail(media);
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

  static int? _int(Object? value) => value is int ? value : null;

  static bool? _bool(Object? value) => value is bool ? value : null;

  static List<dynamic> _list(Object? value) =>
      value is List<dynamic> ? value : const [];
}
