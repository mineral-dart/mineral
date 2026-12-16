/// Images and hover texts attached to an activity.
final class ActivityAssets {
  final String? largeImage;
  final String? largeText;
  final String? largeUrl;
  final String? smallImage;
  final String? smallText;
  final String? smallUrl;

  ActivityAssets({
    this.largeImage,
    this.largeText,
    this.largeUrl,
    this.smallImage,
    this.smallText,
    this.smallUrl,
  });

  factory ActivityAssets.fromJson(Map<String, dynamic> json) {
    return ActivityAssets(
      largeImage: json['large_image'] as String?,
      largeText: json['large_text'] as String?,
      largeUrl: json['large_url'] as String?,
      smallImage: json['small_image'] as String?,
      smallText: json['small_text'] as String?,
      smallUrl: json['small_url'] as String?,
    );
  }
}
