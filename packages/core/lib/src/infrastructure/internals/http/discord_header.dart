import 'package:mineral/services.dart';

final class DiscordHeader(
  @override final String key,
  @override final String value,
) implements Header {
  new contentType(String value) : this('Content-Type', value);
  new accept(String value) : this('Accept', value);
  new authorization(String value) : this('Authorization', value);
  new userAgent(String value) : this('User-Agent', value);
  new auditLogReason(String? value)
    : this('X-Audit-Log-Reason', Uri.encodeComponent(value ?? ''));
}
