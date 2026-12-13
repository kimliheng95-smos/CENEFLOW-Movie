import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String appName = 'CINEFLOW';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Uses `--dart-define=API_BASE_URL=...` if provided; otherwise defaults to
  /// `http://127.0.0.1:8000/api/v1` on Web/Desktop and
  /// `http://10.0.2.2:8000/api/v1` on Android Emulator.
  static String get apiBaseUrl {
    if (_envBaseUrl.isNotEmpty) return _envBaseUrl;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return 'http://127.0.0.1:8000/api/v1';
    }
    return 'http://10.0.2.2:8000/api/v1';
  }

  static const String displayTimezone = 'Asia/Phnom_Penh';
  static const int phnomPenhUtcOffsetHours = 7;

  /// Enable sandbox KHQR simulation controls in non-production builds.
  static const bool enableSandboxSimulator = bool.fromEnvironment(
    'ENABLE_SANDBOX_SIMULATOR',
    defaultValue: true,
  );
}
