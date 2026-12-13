class ApiConfig {
  ApiConfig._();

  static const Map<String, String> ngrokHeaders = {
    'ngrok-skip-browser-warning': 'true',
  };

  static Uri restUri(String baseUrl, String path) {
    final base = Uri.parse(baseUrl);
    final normalizedPath =
        base.path.endsWith('/api') && path.startsWith('/api/')
            ? path.substring(4)
            : path;
    return base.replace(
        path: '${base.path.replaceFirst(RegExp(r'/$'), '')}$normalizedPath');
  }

  /// Base URL REST API (dapat berupa origin atau origin + /api).
  static String get restBaseUrl => const String.fromEnvironment(
        'WEATHER_API_URL',
        defaultValue: 'http://10.0.2.2:8000',
      ).replaceAll(RegExp(r'/$'), '');

  /// Endpoint GraphQL service.
  static String get graphqlUrl => const String.fromEnvironment(
        'GRAPHQL_URL',
        defaultValue: 'http://10.0.2.2:8001/graphql',
      ).replaceAll(RegExp(r'/$'), '');

  /// Web Client ID untuk Google Sign-In (serverClientId).
  static const String googleServerClientId =
      '653759599346-vr3dpnrfmncdke6k819sdcc4uddbgfpr.apps.googleusercontent.com';
}
