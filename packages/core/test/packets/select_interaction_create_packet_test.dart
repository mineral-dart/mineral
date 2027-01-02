import 'dart:async';

import 'package:mineral/api.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/events.dart';
import 'package:mineral/src/domains/common/answer_waits.dart';
import 'package:mineral/src/domains/common/runtime_state.dart';
import 'package:mineral/src/infrastructure/internals/packets/listeners/interactions/select_interaction_create_packet.dart';
import 'package:mineral/src/infrastructure/internals/wss/shard_message.dart';
import 'package:mineral/src/testing/fake_logger.dart';
import 'package:test/test.dart';

import '../helpers/fake_entity_context.dart';
import '../helpers/fake_marshaller.dart';
import '../helpers/raw_payloads.dart';

final class _Recorder(final List<String> log)
    implements InteractiveComponentManagerContract {
  final List<List> params = [];

  @override
  void Function(
    InteractiveComponent component,
    Object error,
    StackTrace stackTrace,
  )?
  onComponentError;

  @override
  FutureOr<void> Function(ComponentFailure failure)? onComponentFailure;

  @override
  void register(InteractiveComponent component) {}

  @override
  Future<void> dispatch(String customId, List params) async {
    log.add('component');
    this.params.add(params);
  }

  @override
  T get<T extends InteractiveComponent>(String customId) =>
      throw UnimplementedError();
}

final class _UserPart implements UserPartContract {
  final List<Object> requested = [];

  @override
  Future<User?> get(Object id, {bool force = false}) async {
    requested.add(id);
    return null;
  }
}

final class _RolePart implements RolePartContract {
  int calls = 0;

  @override
  Future<Role?> get(Object guildId, Object id, {bool force = false}) async {
    calls++;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _ChannelPart implements ChannelPartContract {
  int fetches = 0;
  final List<Object> gets = [];

  @override
  Future<T?> get<T extends Channel>(Object id, {bool force = false}) async {
    gets.add(id);
    return null;
  }

  @override
  Future<Map<Snowflake, T>> fetch<T extends Channel>(
    Object guildId, {
    bool force = false,
  }) async {
    fetches++;
    return {};
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

final class _DataStore implements DataStoreContract {
  @override
  final _UserPart user = _UserPart();
  @override
  final _RolePart role = _RolePart();
  @override
  final _ChannelPart channel = _ChannelPart();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

Map<String, dynamic> _payload({
  required ComponentType type,
  required bool guild,
  Map<String, dynamic>? resolved = const {},
  List<String> values = const [],
}) {
  return {
    'id': '1100000000000000001',
    'application_id': '1100000000000000002',
    'type': InteractionType.messageComponent.value,
    'data': {
      'component_type': type.value,
      'custom_id': 'menu',
      'values': values,
      'resolved': ?resolved,
    },
    'channel_id': '1100000000000000003',
    'token': 'interaction-token',
    'version': 1,
    'message': {'id': '1100000000000000005'},
    if (guild) ...{
      'guild_id': '1100000000000000007',
      'member': {
        'user': rawUser('1100000000000000004'),
        'roles': <String>[],
        'joined_at': '2024-01-01T00:00:00.000Z',
        'flags': 0,
        'permissions': '0',
      },
    } else
      'user': rawUser('1100000000000000004'),
  };
}

ShardMessage<dynamic> _msg(Map<String, dynamic> payload) => ShardMessage(
  type: 'INTERACTION_CREATE',
  opCode: .dispatch,
  sequence: 1,
  payload: payload,
);

void main() {
  late List<String> log;
  late _Recorder components;
  late _DataStore dataStore;
  late SelectInteractionCreatePacket packet;
  late List<Event> events;
  late RuntimeState runtimeState;
  late List<Object> payloads;

  void dispatch<T extends Object>({
    required Event event,
    required T payload,
    bool Function(String?)? constraint,
  }) {
    log.add('event');
    events.add(event);
    payloads.add(payload);
  }

  setUp(() {
    log = [];
    events = [];
    payloads = [];
    components = _Recorder(log);
    dataStore = _DataStore();
    runtimeState = RuntimeState();
    final ctx = fakeEntityContext(
      dataStore: dataStore,
      runtimeState: runtimeState,
    );
    packet = SelectInteractionCreatePacket(
      logger: FakeLogger(),
      marshaller: FakeMarshaller(),
      dataStore: dataStore,
      interactiveComponent: components,
      entityContext: ctx,
    );
  });

  group('mentionable select', () {
    test('in a DM resolves users only, never touches roles, and dispatches '
        'the private event before the component', () async {
      await packet.listen(
        _msg(
          _payload(
            type: .mentionableSelectMenu,
            guild: false,
            values: ['1100000000000000009', '1100000000000000010'],
            resolved: {
              'users': {'1100000000000000009': {}},
              'roles': {'1100000000000000010': {}},
            },
          ),
        ),
        dispatch,
      );

      expect(dataStore.user.requested, ['1100000000000000009']);
      expect(dataStore.role.calls, 0);
      expect(log, ['event', 'component']);
      expect(events, [Event.privateMentionableSelect]);
      expect(
        (payloads.single as PrivateMentionableSelectArgs).ctx,
        isA<PrivateSelectContext>(),
      );
    });

    test('in a guild resolves roles and dispatches the guild event before '
        'the component', () async {
      await packet.listen(
        _msg(
          _payload(
            type: .mentionableSelectMenu,
            guild: true,
            values: ['1100000000000000010'],
            resolved: {
              'roles': {'1100000000000000010': {}},
            },
          ),
        ),
        dispatch,
      );

      expect(dataStore.role.calls, 1);
      expect(log, ['event', 'component']);
      expect(events, [Event.guildMentionableSelect]);
    });
  });

  group('channel select', () {
    test('in a DM skips the guild fetch, runs the component with no '
        'channels and dispatches no event', () async {
      await packet.listen(
        _msg(
          _payload(
            type: .channelSelectMenu,
            guild: false,
            resolved: {
              'channels': {'1100000000000000020': {}},
            },
          ),
        ),
        dispatch,
      );

      expect(dataStore.channel.gets, isEmpty);
      expect(log, ['component']);
      expect(components.params.single[1], isEmpty);
      expect(events, isEmpty);
    });

    test('in a guild gets the picked channel and dispatches the guild event before '
        'the component', () async {
      await packet.listen(
        _msg(
          _payload(
            type: .channelSelectMenu,
            guild: true,
            values: ['1100000000000000020'],
            resolved: {
              'channels': {'1100000000000000020': {}},
            },
          ),
        ),
        dispatch,
      );

      expect(dataStore.channel.gets, ['1100000000000000020']);
      expect(dataStore.channel.fetches, 0);
      expect(log, ['event', 'component']);
      expect(events, [Event.guildChannelSelect]);
    });
  });

  group('a cleared menu', () {
    for (final (type, guild, event) in <(ComponentType, bool, Event?)>[
      (.userSelectMenu, true, .guildMemberSelect),
      (.userSelectMenu, false, .privateUserSelect),
      (.roleSelectMenu, true, .guildRoleSelect),
      (.channelSelectMenu, true, .guildChannelSelect),
      (.channelSelectMenu, false, null),
      (.mentionableSelectMenu, true, .guildMentionableSelect),
      (.mentionableSelectMenu, false, .privateMentionableSelect),
      (.textSelectMenu, true, .guildTextSelect),
    ]) {
      for (final resolved in [null, const <String, dynamic>{}]) {
        test('${type.name}, guild: $guild, resolved: $resolved', () async {
          await packet.listen(
            _msg(_payload(type: type, guild: guild, resolved: resolved)),
            dispatch,
          );

          expect(events, [?event]);
          expect(components.params.single[1], isEmpty);
        });
      }
    }
  });

  group('wait', () {
    test('a handler that waits for the choice gets neither the event nor '
        'the component', () async {
      final answer = runtimeState.waits.open<ReceivedSelect>(
        (_) => true,
        timeout: const Duration(seconds: 5),
      );

      await packet.listen(
        _msg(_payload(type: .textSelectMenu, guild: true, values: ['a'])),
        dispatch,
      );

      expect(log, isEmpty);
      expect((await answer)?.values, ['a']);
    });
  });

  group('constraint', () {
    test('accepts a null customId filter', () async {
      final constraints = <bool Function(String?)?>[];
      void capture<T extends Object>({
        required Event event,
        required T payload,
        bool Function(String?)? constraint,
      }) {
        constraints.add(constraint);
      }

      await packet.listen(
        _msg(
          _payload(
            type: .mentionableSelectMenu,
            guild: true,
            values: ['1100000000000000010'],
            resolved: {
              'roles': {'1100000000000000010': {}},
            },
          ),
        ),
        capture,
      );

      expect(constraints, hasLength(1));
      expect(constraints.single!(null), isTrue);
      expect(constraints.single!('menu'), isTrue);
      expect(constraints.single!('other'), isFalse);
    });
  });
}
