import 'package:mineral/contracts.dart';
import 'package:mineral/src/api/common/channel_permissions.dart';
import 'package:mineral/src/api/common/permissions.dart';
import 'package:mineral/src/api/common/snowflake.dart';
import 'package:mineral/src/api/guild/member.dart';
import 'package:mineral/src/api/guild/role.dart';
import 'package:mineral/src/api/private/user.dart';

final class InteractionPayload {
  final MarshallerContract _marshaller;
  final DataStoreContract _datastore;
  final Map<String, dynamic> _json;

  const InteractionPayload(this._marshaller, this._datastore, this._json);

  String? get guildId => _json['guild_id'] as String?;

  Map<String, dynamic>? get _member => _json['member'] as Map<String, dynamic>?;

  Map<String, dynamic>? get _user =>
      _json['user'] as Map<String, dynamic>? ??
      _member?['user'] as Map<String, dynamic>?;

  String? get invokerId => _user?['id'] as String?;

  Future<User?> get user async => switch (_user) {
    final json? => await _buildUser(json),
    null => null,
  };

  Future<Member?> get member async => switch ((guildId, _member)) {
    (final guildId?, final json?) => await _buildMember(guildId, json),
    _ => null,
  };

  Future<User?> resolveUser(String id) async =>
      switch (_resolved('users', id)) {
        final json? => await _buildUser(json),
        null => await _datastore.user.get(id, false),
      };

  bool isResolvedOutsideGuild(String id) =>
      _resolved('users', id) != null && _resolved('members', id) == null;

  Future<Member?> resolveMember(String guildId, String id) async =>
      switch ((_resolved('members', id), _resolved('users', id))) {
        (final member?, final user?) => await _buildMember(guildId, {
          ...member,
          'user': user,
        }),
        _ => await _datastore.member.get(guildId, id, false),
      };

  Future<Role?> resolveRole(String guildId, String id) async =>
      switch (_resolved('roles', id)) {
        final json? => await _buildRole(guildId, json),
        null => await _datastore.role.get(guildId, id, false),
      };

  static Map<Snowflake, ChannelPermissions> channelPermissionsOf(
    Map<String, dynamic> json,
  ) => {
    for (final MapEntry(:key, :value) in _entries(json, 'channels').entries)
      if (value is Map<String, dynamic>)
        Snowflake(key): ChannelPermissions(
          bot: _permissions(value['app_permissions']),
          user: _permissions(value['permissions']),
        ),
  };

  static Permissions? _permissions(Object? raw) => switch (raw) {
    final String raw => Permissions.fromInt(int.parse(raw)),
    _ => null,
  };

  static Map<String, dynamic> _entries(Map<String, dynamic> json, String kind) {
    final data = json['data'];
    final resolved = data is Map<String, dynamic> ? data['resolved'] : null;
    final entries = resolved is Map<String, dynamic> ? resolved[kind] : null;
    return entries is Map<String, dynamic> ? entries : const {};
  }

  Map<String, dynamic>? _resolved(String kind, String id) {
    final entry = _entries(_json, kind)[id];
    return entry is Map<String, dynamic> ? entry : null;
  }

  Future<User> _buildUser(Map<String, dynamic> json) async {
    final serializer = _marshaller.serializers.user;
    return serializer.serialize(serializer.convert(json));
  }

  Future<Member> _buildMember(String guildId, Map<String, dynamic> json) async {
    final serializer = _marshaller.serializers.member;
    return serializer.serialize(
      serializer.convert({...json, 'guild_id': guildId}),
    );
  }

  Future<Role> _buildRole(String guildId, Map<String, dynamic> json) async {
    final serializer = _marshaller.serializers.role;
    return serializer.serialize(
      serializer.convert({...json, 'guild_id': guildId}),
    );
  }
}
