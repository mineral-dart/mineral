import 'package:http/http.dart' as http;
import 'package:mineral/api.dart';
import 'package:mineral/src/domains/services/http/replayable_multipart_file.dart';

typedef AttachmentResult = (
  List<Map<String, dynamic>>,
  List<http.MultipartFile>,
);

AttachmentResult makeAttachmentFromBuilder(MessageBuilder builder) {
  final components = builder.build();
  final files = <http.MultipartFile>[];
  for (final component in components) {
    _collectFiles(component, files);
  }

  return (components, files);
}

void _collectFiles(
  Map<String, dynamic> component,
  List<http.MultipartFile> files,
) {
  final type = component['type'];
  final children = [
    if (type == ComponentType.mediaGallery.value)
      ...?component['items'] as List<dynamic>?,
    if (type == ComponentType.container.value)
      ...?component['components'] as List<dynamic>?,
    if (type == ComponentType.collapsible.value)
      for (final item in component['items'] as List<dynamic>)
        ...(item as Map<String, dynamic>)['components'] as List<dynamic>,
    if (type == ComponentType.section.value) ?component['accessory'],
  ];

  final file = _prepareAsset(component, files.length);
  if (file != null) {
    files.add(file);
  }

  for (final child in children) {
    _collectFiles(child as Map<String, dynamic>, files);
  }
}

http.MultipartFile? _prepareAsset(dynamic payload, int filesLength) {
  final media = payload['media'] as Map<String, dynamic>?;
  final url = media?['url'] as String?;

  if (url != null &&
      url.startsWith('attachment://') &&
      payload['bytes'] != null) {
    final filename = url.replaceFirst('attachment://', '');

    final bytes = payload['bytes'] as List<int>;

    final multipartFile = ReplayableMultipartFile(
      () => http.MultipartFile.fromBytes(
        'files[$filesLength]',
        bytes,
        filename: filename,
      ),
    );

    payload['url'] = 'attachment://$filename';
    payload['file'] = {'url': 'attachment://$filename', 'name': filename};
    payload['bytes'] = null;

    return multipartFile;
  }

  return null;
}
