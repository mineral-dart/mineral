import 'package:mineral/src/api/common/entity_equality.dart';
import 'package:mineral/src/api/common/permission.dart';

final class Permissions(final int raw, final List<Permission> _permissions)
    with ValueEquality {
  @override
  List<Object?> get values => [raw, _permissions.toSet()];

  List<Permission> get list => _permissions;

  bool has(Permission permission) => _permissions.contains(permission);

  factory fromInt(int raw) {
    final permissions = Permission.values
        .where((permission) => raw & permission.value == permission.value)
        .toList();
    return Permissions(raw, permissions);
  }
}
