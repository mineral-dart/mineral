import 'package:mineral/api.dart';

final class MediaGallery implements MessageComponent {
  ComponentType get type => ComponentType.mediaGallery;
  final List<MediaItem> _items;

  MediaGallery({required List<MediaItem> items}) : _items = items {
    if (items.isEmpty || items.length > 10) {
      throw ArgumentError('MediaGallery must contain between 1 and 10 items.');
    }
  }

  /// The media items of the gallery.
  List<MediaItem> get items => List.unmodifiable(_items);

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'items': _items.map((e) => e.toJson()).toList(),
    };
  }
}
