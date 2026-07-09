import 'endpoints.dart';
/// Runtime configuration for the API host. The base URL is mutable so a future
/// Settings screen can point the app at a different server.
class AppConfig {
  AppConfig._();

  /// Android emulator reaches the host machine at 10.0.2.2. For a physical
  /// device or production, override this (e.g. from Settings).
  static String baseUrl = Endpoints.baseUrl;

  static String get baseApiUrl => '$baseUrl/api/v1';

  static bool isValidUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    return uri != null && (uri.isScheme('http') || uri.isScheme('https'));
  }

  static String normalizeUrl(String url) => url.trim().replaceAll(RegExp(r'/+$'), '');
}
