import 'package:env_guard/env_guard.dart';
import 'package:mineral/contracts.dart';
import 'package:mineral/src/infrastructure/internals/wss/encoding_strategies/websocket_encoder.dart';

enum DartEnv implements Enumerable<String> {
  development('development'),
  production('production');

  @override
  final String value;

  const DartEnv(this.value);
}

final class AppEnv implements DefineEnvironment {
  static final String dartEnv = 'DART_ENV';
  static final String token = 'TOKEN';
  static final String discordRestHttpVersion = 'DISCORD_REST_API_VERSION';
  static final String discordWssVersion = 'DISCORD_WS_VERSION';
  static final String intent = 'INTENT';
  static final String logLevel = 'LOG_LEVEL';
  static final String discordWssEncoding = 'DISCORD_WS_ENCODING';

  AppEnv({
    bool token = true,
    bool intent = true,
    bool discordRestHttpVersion = true,
    bool discordWssVersion = true,
  }) : schema = {
         dartEnv: env.enumerable(DartEnv.values),
         AppEnv.token: token ? env.string() : env.string().optional(),
         AppEnv.discordRestHttpVersion: discordRestHttpVersion
             ? env.number()
             : env.number().optional(),
         AppEnv.discordWssVersion: discordWssVersion
             ? env.number()
             : env.number().optional(),
         AppEnv.intent: intent ? env.number() : env.number().optional(),
         logLevel: env.enumerable(LogLevel.values),
         discordWssEncoding: env.enumerable(WebsocketEncoder.values).optional(),
       };

  @override
  final Map<String, EnvSchema> schema;
}
