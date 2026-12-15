import 'package:http/http.dart' as http;
import 'package:mineral/api.dart';

typedef AttachmentResult = (
  List<Map<String, dynamic>>,
  List<http.MultipartFile>,
);

typedef MessagePayloadResult = (Map<String, dynamic>, List<http.MultipartFile>);

MessagePayloadResult makeMessagePayload(
  MessageBuilder builder, {
  bool ephemeral = false,
}) {
  final embeds = builder.buildEmbeds();
  final (components, files) = makeAttachmentFromBuilder(builder);

  if (embeds.isNotEmpty && components.isNotEmpty) {
    throw StateError(
      'A message cannot contain both embeds and Components V2 components.',
    );
  }

  final flags =
      (embeds.isEmpty ? MessageFlagType.isComponentV2.value : 0) +
      (ephemeral ? MessageFlagType.ephemeral.value : 0);

  return (
    {
      if (flags != 0) 'flags': flags,
      if (embeds.isEmpty) 'components': components else 'embeds': embeds,
    },
    files,
  );
}

AttachmentResult makeAttachmentFromBuilder(MessageBuilder builder) {
  final components = builder.build();
  final files = <http.MultipartFile>[];

  for (int i = 0; i < components.length; i++) {
    final comp = components[i];

    if (comp['type'] == ComponentType.file.value) {
      final file = _prepareAsset(comp, files.length);

      if (file != null) {
        files.add(file);
      }

      continue;
    }

    if (comp['type'] == ComponentType.mediaGallery.value) {
      final items = comp['items'] as List<dynamic>?;
      if (items != null) {
        for (final item in items) {
          final file = _prepareAsset(item, files.length);

          if (file != null) {
            files.add(file);
          }
        }
      }
    }
  }

  return (components, files);
}

http.MultipartFile? _prepareAsset(dynamic payload, int filesLength) {
  final media = payload['media'] as Map<String, dynamic>?;
  final url = media?['url'] as String?;

  if (url != null &&
      url.startsWith('attachment://') &&
      payload['bytes'] != null) {
    final filename = url.replaceFirst('attachment://', '');

    final multipartFile = http.MultipartFile.fromBytes(
      'files[$filesLength]',
      payload['bytes'] as List<int>,
      filename: filename,
    );

    payload['url'] = 'attachment://$filename';
    payload['file'] = {'url': 'attachment://$filename', 'name': filename};
    payload['bytes'] = null;

    return multipartFile;
  }

  return null;
}
