import 'package:mineral/api.dart';

import 'fake_marshaller.dart';
import 'raw_payloads.dart';

Future<User> fakeUser([String id = '3']) async {
  final serializer = FakeMarshaller().serializers.user;
  return await serializer.serialize(serializer.convert(rawUser(id)));
}
