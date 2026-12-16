import 'package:mineral/src/api/common/image_asset.dart';
import 'package:test/test.dart';

void main() {
  final asset = ImageAsset(['icons', '123'], 'abc');

  test('avif extension', () {
    expect(ImageExtension.avif.value, '.avif');
    final values = ImageExtension.values;
    expect(
      values.indexOf(ImageExtension.avif),
      values.indexOf(ImageExtension.webp) + 1,
    );
  });

  test('url getter is unchanged', () {
    expect(asset.url, 'https://cdn.discordapp.com/icons/123/abc.png');
  });

  test('makeUrl default is png', () {
    expect(asset.makeUrl(), 'https://cdn.discordapp.com/icons/123/abc.png');
  });

  test('makeUrl with extension and size', () {
    expect(
      asset.makeUrl(extension: ImageExtension.avif, size: 256),
      'https://cdn.discordapp.com/icons/123/abc.avif?size=256',
    );
  });

  test('makeUrl animated only', () {
    expect(
      asset.makeUrl(extension: ImageExtension.webp, animated: true),
      'https://cdn.discordapp.com/icons/123/abc.webp?animated=true',
    );
  });

  test('makeUrl animated and size', () {
    expect(
      asset.makeUrl(extension: ImageExtension.gif, size: 64, animated: true),
      'https://cdn.discordapp.com/icons/123/abc.gif?size=64&animated=true',
    );
  });

  test('makeUrl rejects invalid size', () {
    expect(() => asset.makeUrl(size: 8), throwsArgumentError);
    expect(() => asset.makeUrl(size: 5000), throwsArgumentError);
  });
}
