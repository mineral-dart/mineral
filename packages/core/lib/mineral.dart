/// The main entry-point for building bots with Mineral.
///
/// Imports everything a bot developer needs in one line:
/// ```dart
/// import 'package:mineral/mineral.dart';
/// ```
///
/// The HTTP client, the encoders, the marshaller and the other implementations
/// are in `package:mineral/services.dart`.
library;

export 'package:mineral/api.dart';
export 'package:mineral/container.dart';
export 'package:mineral/contracts.dart';
export 'package:mineral/events.dart';
export 'package:mineral/services.dart'
    show EnvPlaceholder, FileStorage, MemoryStorage, Placeholder;
export 'package:mineral/utils.dart';
