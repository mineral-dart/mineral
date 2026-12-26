import 'package:mineral/api.dart' show Permission;

final List<Permission> _known = [
  for (final p in Permission.values)
    if (p != Permission.unknown) p,
];

/// The bitfield with every permission Discord defines.
int get allPermissionBits => bitsOf(_known);

/// ORs the bits of [permissions]; [Permission.unknown] has none.
int bitsOf(Iterable<Permission> permissions) => permissions.fold(
  0,
  (bits, p) => p == Permission.unknown ? bits : bits | p.value,
);

/// Whether [bits] hold [Permission.administrator].
bool isAdministrator(int bits) => bits & Permission.administrator.value != 0;
