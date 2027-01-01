import 'package:env_guard/env_guard.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/wss/encoding_strategies/websocket_encoder.dart';

enum DartEnv(@override final String value) implements Enumerable<String> {
  development('development'),
  production('production'),
}

final class AppEnv({
  bool token = true,
  bool intent = true,
  bool discordRestHttpVersion = true,
  bool discordWssVersion = true,
}) implements DefineEnvironment {
  static final String dartEnv = 'DART_ENV';
  static final String token = 'TOKEN';
  static final String discordRestHttpVersion = 'DISCORD_REST_API_VERSION';
  static final String discordWssVersion = 'DISCORD_WS_VERSION';
  static final String intent = 'INTENT';
  static final String logLevel = 'LOG_LEVEL';
  static final String discordWssEncoding = 'DISCORD_WS_ENCODING';

  /// [token] and [intent] tell whether the variable is required.
  ///
  /// [discordRestHttpVersion] and [discordWssVersion] have no effect: both
  /// variables are always optional and default to 10.
  this;

  static const _discordApiVersion = 10;

  @override
  final Map<String, EnvSchema> schema = {
    dartEnv: env.enumerable(DartEnv.values),
    AppEnv.token: token ? env.string() : _OptionalSchema(env.string()),
    AppEnv.discordRestHttpVersion: _OptionalSchema(
      env.number(),
      fallback: _discordApiVersion,
    ),
    AppEnv.discordWssVersion: _OptionalSchema(
      env.number(),
      fallback: _discordApiVersion,
    ),
    AppEnv.intent: intent ? env.number() : _OptionalSchema(env.number()),
    logLevel: _OptionalSchema(
      env.enumerable(LogLevel.values),
      fallback: LogLevel.info,
    ),
    discordWssEncoding: env.enumerable(WebsocketEncoder.values).optional(),
  };
}

/// An absent variable takes [fallback].
///
/// `optional()` from env_guard stores `null` for an absent variable, then
/// rejects that `null` the next time the same [Env] is validated.
final class const _OptionalSchema(
  final EnvSchema _schema, {
  final Object? fallback,
}) implements EnvSchema {
  @override
  void parse(GuardContext ctx, PropertyContext field) {
    if (field.value == null || field.value is MissingValue) {
      field.mutate(fallback);
      return;
    }

    _schema.parse(ctx, field);
  }

  @override
  EnvSchema clone() => _OptionalSchema(_schema.clone(), fallback: fallback);
}
