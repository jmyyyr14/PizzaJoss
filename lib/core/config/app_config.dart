class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.pizzajoss.app',
  );

  static const String openRouterApiKey = String.fromEnvironment(
    'OPENROUTER_API_KEY',
    defaultValue: '',
  );

  static const Duration httpTimeout = Duration(seconds: 12);
  static const Duration chatTimeout = Duration(seconds: 20);
}
