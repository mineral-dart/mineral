import 'package:mineral/api.dart';

/// A modal component to upload between 0 and 10 files.
///
/// It must be placed inside a [Label]. On submit, the handler receives the
/// uploaded files as a `List<Attachment>`, empty when nothing is uploaded.
final class FileUpload implements ModalComponent {
  ComponentType get type => ComponentType.fileUpload;

  final String customId;
  final int? minValues;
  final int? maxValues;
  final bool? isRequired;
  final List<String>? fileTypes;

  /// Creates a file upload.
  ///
  /// [fileTypes] holds at most 10 entries, each `image`, `video`, `audio` or a
  /// dot-prefixed extension. Throws an [ArgumentError] when a limit is
  /// exceeded, or when [minValues] is 0 while the upload is required.
  FileUpload(
    this.customId, {
    this.minValues,
    this.maxValues,
    this.isRequired,
    this.fileTypes,
  }) {
    if (customId.isEmpty || customId.length > 100) {
      throw ArgumentError.value(
        customId,
        'customId',
        'must be 1-100 characters',
      );
    }
    if (minValues != null && (minValues! < 0 || minValues! > 10)) {
      throw ArgumentError.value(minValues, 'minValues', 'must be 0-10');
    }
    if (maxValues != null && (maxValues! < 1 || maxValues! > 10)) {
      throw ArgumentError.value(maxValues, 'maxValues', 'must be 1-10');
    }
    if (minValues != null && maxValues != null && minValues! > maxValues!) {
      throw ArgumentError.value(
        minValues,
        'minValues',
        'must not exceed maxValues',
      );
    }
    if (minValues == 0 && isRequired != false) {
      throw ArgumentError.value(
        minValues,
        'minValues',
        'must be at least 1 unless isRequired is false',
      );
    }
    if (fileTypes != null) {
      if (fileTypes!.length > 10) {
        throw ArgumentError.value(
          fileTypes!.length,
          'fileTypes',
          'must hold at most 10 entries',
        );
      }
      for (final type in fileTypes!) {
        final isGroup = type == 'image' || type == 'video' || type == 'audio';
        final isExtension = type.length > 1 && type.startsWith('.');
        if (!isGroup && !isExtension) {
          throw ArgumentError.value(
            type,
            'fileTypes',
            'must be image, video, audio or a dot-prefixed extension',
          );
        }
      }
    }
  }

  @override
  Map<String, dynamic> toJson() {
    return {
      'type': type.value,
      'custom_id': customId,
      if (minValues != null) 'min_values': minValues,
      if (maxValues != null) 'max_values': maxValues,
      if (isRequired != null) 'required': isRequired,
      if (fileTypes != null) 'file_types': fileTypes,
    };
  }
}
