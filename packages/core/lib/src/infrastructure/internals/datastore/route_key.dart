/// Identifies a Discord API route for rate-limit bucketing.
///
/// Discord scopes per-route limits by HTTP method and the top-level
/// "major" parameters: `channel_id`, `guild_id`, `webhook_id` (and
/// `webhook_token` for webhook execution). Other path parameters (message
/// ids, member ids, etc.) are minor and shared across the same route.
final class RouteKey {
  final String method;
  final String normalizedPath;

  /// Method and path with every major parameter and token segment replaced
  /// by a placeholder. Identical for all channels, guilds, webhooks and
  /// tokens of one API route, and never contains a raw token.
  final String template;

  /// Identity of the rate-limit scope inside [template]: the channel id,
  /// the guild id, the webhook id, or for webhook and interaction routes the
  /// id followed by the hash of the token (never the token itself). Empty
  /// when the route has no major parameter.
  final String majorParameter;

  /// Whether the path holds the token of an interaction or of a webhook.
  bool get hasToken => template.contains('{token}');

  const RouteKey._(
    this.method,
    this.normalizedPath,
    this.template,
    this.majorParameter,
  );

  factory RouteKey(String method, String path) {
    final upper = method.toUpperCase();
    final analysis = _analyze(upper, path);
    return RouteKey._(
      upper,
      analysis.normalized,
      analysis.template,
      analysis.major,
    );
  }

  static ({String normalized, String template, String major}) _analyze(
    String method,
    String path,
  ) {
    final pathOnly = path.split('?').first;
    final segments = pathOnly.split('/').where((s) => s.isNotEmpty).toList();

    final out = <String>[];
    final template = <String>[];
    String? base;
    String? token;
    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i];
      final previous = i == 0 ? '' : segments[i - 1];

      String normalized;
      if (_isMajorParameter(previous)) {
        normalized = segment;
      } else if (_isSnowflake(segment)) {
        normalized = '{id}';
      } else if (previous == 'reactions' && segment != '@me') {
        normalized = '{emoji}';
      } else {
        normalized = segment;
      }
      out.add(normalized);

      final scope = i >= 2 ? segments[i - 2] : '';
      if (scope == 'webhooks' || scope == 'interactions') {
        token ??= segment;
        template.add('{token}');
        continue;
      }

      switch (previous) {
        case 'channels':
          base ??= segment;
          template.add('{channel}');
        case 'guilds':
          base ??= segment;
          template.add('{guild}');
        case 'webhooks':
          base ??= segment;
          template.add('{webhook}');
        case 'interactions':
          base ??= segment;
          template.add(normalized);
        case 'invites' || 'templates':
          template.add('{code}');
        default:
          template.add(normalized);
      }
    }

    final suffix =
        method == 'DELETE' &&
            out.length == 4 &&
            out[0] == 'channels' &&
            out[2] == 'messages' &&
            out[3] == '{id}'
        ? '::delete-message'
        : '';

    final major = token == null
        ? (base ?? '')
        : '${base ?? ''}:${token.hashCode}';

    return (
      normalized: '/${out.join('/')}$suffix',
      template: '$method /${template.join('/')}$suffix',
      major: major,
    );
  }

  static bool _isMajorParameter(String previous) {
    return previous == 'channels' ||
        previous == 'guilds' ||
        previous == 'webhooks';
  }

  static bool _isSnowflake(String segment) {
    if (segment.isEmpty) {
      return false;
    }
    if (segment.length < 15 || segment.length > 21) {
      return false;
    }
    for (final code in segment.codeUnits) {
      if (code < 0x30 || code > 0x39) {
        return false;
      }
    }
    return true;
  }

  /// Returns a human-readable representation of this route with sensitive
  /// credential segments redacted.
  ///
  /// The raw token that follows the webhook/interaction id is masked with
  /// `***` so that it is never exposed in log output (CWE-532).
  /// Bucketing identity ([normalizedPath], [==], [hashCode]) is unaffected.
  String get redactedString {
    final redacted = _redactTokenSegments(normalizedPath);
    return '$method $redacted';
  }

  /// Replaces the token segment that immediately follows a webhook or
  /// interaction id with `***`.
  ///
  /// Patterns handled:
  ///   `/webhooks/<id>/<token>[/...]`   — id kept as raw snowflake (major param)
  ///   `/interactions/{id}/<token>[/...]` — id normalised to `{id}` placeholder
  static String _redactTokenSegments(String path) {
    final segments = path.split('/');
    // segments[0] is always '' because path starts with '/'
    final out = <String>[];
    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i];
      if (i >= 3) {
        final routeClass = segments[i - 2]; // e.g. 'webhooks' or 'interactions'
        // For webhooks the id is raw (major param); for interactions it is
        // normalised to '{id}'.  Either way, position i is the token segment.
        if (routeClass == 'webhooks' || routeClass == 'interactions') {
          out.add('***');
          continue;
        }
      }
      out.add(segment);
    }
    return out.join('/');
  }

  @override
  String toString() => redactedString;

  @override
  bool operator ==(Object other) =>
      other is RouteKey &&
      other.method == method &&
      other.normalizedPath == normalizedPath;

  @override
  int get hashCode => Object.hash(method, normalizedPath);
}
