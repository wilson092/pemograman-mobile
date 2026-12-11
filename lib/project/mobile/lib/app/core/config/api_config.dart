class ApiConfig {
  ApiConfig._();

  /// Base URL REST API FastAPI (ganti ke IP VPS saat deployment).
  static String get restBaseUrl => const String.fromEnvironment(
        'WEATHER_API_URL',
        defaultValue: 'http://10.0.2.2:8000',
      ).replaceAll(RegExp(r'/$'), '');

  /// Endpoint GraphQL service (ganti ke http://<IP_VPS>:8001/graphql saat deployment).
  static String get graphqlUrl => const String.fromEnvironment(
        'GRAPHQL_URL',
        defaultValue: 'http://10.0.2.2:8001/graphql',
      ).replaceAll(RegExp(r'/$'), '');

  /// Web Client ID untuk Google Sign-In (serverClientId).
  static const String googleServerClientId =
      '653759599346-vr3dpnrfmncdke6k819sdcc4uddbgfpr.apps.googleusercontent.com';
}
