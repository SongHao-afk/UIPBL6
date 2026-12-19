import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

abstract final class AppConfig {
  // Bundled configuration is loaded before Dio is created.
  static String get apiKey => (_env('APP_API_KEY') ?? '').trim();
  // Keep the existing --dart-define overrides for scans and polling.
  static int _positive(String key, int fallback, {int define = 0}) {
    if (define > 0) return define;
    final value = int.tryParse(_env(key)?.trim() ?? '');
    return value != null && value > 0 ? value : fallback;
  }

  static Duration get connectTimeout =>
      Duration(seconds: _positive('APP_CONNECT_TIMEOUT_SECONDS', 30));
  static Duration get sendTimeout =>
      Duration(seconds: _positive('APP_SEND_TIMEOUT_SECONDS', 60));
  static Duration get receiveTimeout =>
      Duration(seconds: _positive('APP_RECEIVE_TIMEOUT_SECONDS', 300));
  static Duration get pollInterval => Duration(
    milliseconds: _positive(
      'APP_POLL_INTERVAL_MS',
      2000,
      define: const int.fromEnvironment('APP_POLL_INTERVAL_MS'),
    ),
  );
  static Duration get scanTimeout => Duration(
    seconds: _positive(
      'APP_SCAN_TIMEOUT_SECONDS',
      600,
      define: const int.fromEnvironment('APP_SCAN_TIMEOUT_SECONDS'),
    ),
  );
  static Duration get explanationTimeout =>
      Duration(seconds: _positive('APP_EXPLANATION_TIMEOUT_SECONDS', 600));

  static Future<void> load() async {
    if (!dotenv.isInitialized) await dotenv.load(fileName: '.env');
  }

  static String? _env(String name) =>
      dotenv.isInitialized ? dotenv.maybeGet(name) : null;

  static bool get allowHttp {
    final raw = _env('APP_ALLOW_HTTP');
    if (raw == null) return kDebugMode;
    if (raw.toLowerCase() == 'true') return true;
    if (raw.toLowerCase() == 'false') return false;
    throw const FormatException('APP_ALLOW_HTTP must be true or false.');
  }

  static String get baseUrl {
    final value = _env('APP_API_BASE_URL');
    if (value == null || value.trim().isEmpty) {
      throw const FormatException('Set APP_API_BASE_URL in .env.');
    }
    return validateBaseUrl(value);
  }

  static String validateBaseUrl(String value) {
    final normalized = value.trim();
    final uri = Uri.tryParse(normalized);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        RegExp(r'\s|[\x00-\x1f\x7f\\]').hasMatch(normalized) ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw const FormatException(
        'Use an IP address or HTTP(S) server URL without a path, query or credentials.',
      );
    }
    if (uri.port < 1 || uri.port > 65535) {
      throw const FormatException('Server port must be between 1 and 65535.');
    }
    if (RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(uri.host) &&
        uri.host.split('.').any((part) => int.parse(part) > 255)) {
      throw const FormatException(
        'Enter a valid IPv4 address, such as 192.168.1.6.',
      );
    }
    if (uri.scheme == 'http' && !allowHttp) {
      throw const FormatException(
        'This build requires HTTPS. Use an HTTPS server URL.',
      );
    }
    return uri.origin;
  }
}
