import 'package:mineral/src/api/guild/audit_log/audit_log.dart';
import 'package:test/test.dart';

void main() {
  test('new audit log types carry their Discord values', () {
    expect(AuditLogType.channelPositionUpdate.value, 16);
    expect(AuditLogType.rolePositionUpdate.value, 33);
    expect(AuditLogType.voiceChannelStatusCreate.value, 192);
    expect(AuditLogType.voiceChannelStatusDelete.value, 193);
  });

  test('values are unique', () {
    final values = AuditLogType.values.map((e) => e.value).toList();
    expect(values.toSet().length, values.length);
  });
}
