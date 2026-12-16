import 'package:mineral/src/api/common/activity.dart';
import 'package:mineral/src/api/common/activity_assets.dart';
import 'package:mineral/src/api/common/types/activity_status_display_type.dart';
import 'package:test/test.dart';

Map<String, dynamic> _activity({Map<String, dynamic>? extra}) => {
  'name': 'Spotify',
  'type': 4,
  'created_at': 1700000000000,
  'details': 'details',
  'state': 'state',
  ...?extra,
};

void main() {
  group('ActivityStatusDisplayType', () {
    test('values', () {
      expect(ActivityStatusDisplayType.values.map((e) => e.value), [0, 1, 2]);
    });

    test('unknown integer yields null', () {
      expect(ActivityStatusDisplayType.fromValue(9), isNull);
      expect(ActivityStatusDisplayType.fromValue(null), isNull);
      expect(
        ActivityStatusDisplayType.fromValue(2),
        ActivityStatusDisplayType.details,
      );
    });
  });

  group('ActivityAssets', () {
    test('fromJson reads all fields', () {
      final assets = ActivityAssets.fromJson({
        'large_image': 'mp:abc',
        'large_text': 'big',
        'large_url': 'https://example.com/large',
        'small_image': '123',
        'small_text': 'small',
        'small_url': 'https://example.com/small',
      });

      expect(assets.largeImage, 'mp:abc');
      expect(assets.largeText, 'big');
      expect(assets.largeUrl, 'https://example.com/large');
      expect(assets.smallImage, '123');
      expect(assets.smallText, 'small');
      expect(assets.smallUrl, 'https://example.com/small');
    });

    test('fromJson tolerates missing fields', () {
      final assets = ActivityAssets.fromJson({});

      expect(assets.largeImage, isNull);
      expect(assets.smallUrl, isNull);
    });
  });

  group('Activity.fromJson', () {
    test('reads link fields, display type and assets', () {
      final activity = Activity.fromJson(
        _activity(
          extra: {
            'state_url': 'https://example.com/state',
            'details_url': 'https://example.com/details',
            'status_display_type': 1,
            'assets': {'large_image': 'mp:abc', 'large_url': 'https://x.y'},
          },
        ),
      );

      expect(activity.stateUrl, 'https://example.com/state');
      expect(activity.detailsUrl, 'https://example.com/details');
      expect(activity.statusDisplayType, ActivityStatusDisplayType.state);
      expect(activity.assets?.largeImage, 'mp:abc');
      expect(activity.assets?.largeUrl, 'https://x.y');
    });

    test('new fields default to null', () {
      final activity = Activity.fromJson(_activity());

      expect(activity.stateUrl, isNull);
      expect(activity.detailsUrl, isNull);
      expect(activity.statusDisplayType, isNull);
      expect(activity.assets, isNull);
      expect(activity.emoji, isNull);
    });

    test('unknown status_display_type yields null', () {
      final activity = Activity.fromJson(
        _activity(extra: {'status_display_type': 42}),
      );

      expect(activity.statusDisplayType, isNull);
    });

    test('emoji is read from the emoji object', () {
      final activity = Activity.fromJson(
        _activity(
          extra: {
            'id': 'ignored-activity-id',
            'emoji': {
              'name': 'party',
              'id': '41771983429993937',
              'animated': true,
            },
          },
        ),
      );

      expect(activity.name, 'Spotify');
      expect(activity.emoji?.name, 'party');
      expect(activity.emoji?.id, '41771983429993937');
      expect(activity.emoji?.animated, isTrue);
    });

    test('emoji without id and animated', () {
      final activity = Activity.fromJson(
        _activity(
          extra: {
            'emoji': {'name': '🔥'},
          },
        ),
      );

      expect(activity.emoji?.name, '🔥');
      expect(activity.emoji?.id, isNull);
      expect(activity.emoji?.animated, isFalse);
    });
  });
}
