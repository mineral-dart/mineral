/// Test helpers for bots built with Mineral.
///
/// Import this barrel in your bot's test files to get access to fake
/// implementations of Mineral's core services:
/// ```dart
/// import 'package:mineral/mineral_testing.dart';
/// ```
///
/// For the full in-memory bot harness (TestBot, simulators, recorders), use
/// `package:mineral_test` (`packages/test` in this repository).
library;

export 'package:mineral/src/testing/fake_cache_provider.dart';
export 'package:mineral/src/testing/fake_logger.dart';
