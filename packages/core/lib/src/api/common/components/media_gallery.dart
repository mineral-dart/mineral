import 'package:mineral/api.dart';

final class MediaGallery({required final List<MediaItem> _items})
    implements MessageComponent {
  ComponentType get type => ComponentType.mediaGallery;
  this {
    if (_items.isEmpty || _items.length > 10) {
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
