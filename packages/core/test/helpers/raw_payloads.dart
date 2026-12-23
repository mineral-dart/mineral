Map<String, dynamic> rawUser(String id) => {
  'id': id,
  'username': 'user$id',
  'discriminator': '0',
  'global_name': null,
  'avatar': null,
  'public_flags': 0,
};

Map<String, dynamic> rawRole(String id) => {
  'id': id,
  'name': 'role$id',
  'color': 0,
  'hoist': false,
  'position': 1,
  'permissions': '0',
  'managed': false,
  'mentionable': false,
  'flags': 0,
};
