import 'package:mineral/src/api/common/snowflake.dart';

/// An attachment kept on a message when it is edited, with its new metadata.
final class AttachmentUpdate {
  /// The id of an attachment already on the message.
  final Snowflake id;

  /// The new description, or null to leave it unchanged.
  final String? description;

  /// Whether the attachment is blurred as a spoiler, or null to leave it
  /// unchanged.
  final bool? isSpoiler;

  AttachmentUpdate(this.id, {this.description, this.isSpoiler});

  Map<String, dynamic> toJson() => {
    'id': id.value,
    if (description != null) 'description': description,
    if (isSpoiler != null) 'is_spoiler': isSpoiler,
  };
}
