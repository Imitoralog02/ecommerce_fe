import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show appFlavor;

enum AppEnvironment { dev, staging, production }

class AppConfiguration {
  const AppConfiguration._(this.environment, this.apiBaseUrl);
  final AppEnvironment environment;
  final String apiBaseUrl;

  static final current = resolve(
    environment: const String.fromEnvironment('APP_ENV'),
    apiUrl: const String.fromEnvironment('API_BASE_URL'),
    flavor: appFlavor,
    release: kReleaseMode,
  );

  /// Pure resolver also used by tests; explicit ApiClient baseUrl remains
  /// available to transport fixtures without changing global configuration.
  static AppConfiguration resolve({
    String environment = '',
    String apiUrl = '',
    String? flavor,
    bool release = false,
  }) {
    final name = environment.isEmpty ? (flavor ?? 'dev') : environment;
    final selected = AppEnvironment.values.where((value) => value.name == name);
    if (selected.isEmpty || (flavor != null && flavor != name)) {
      throw StateError('APP_ENV must match dev, staging or production flavor.');
    }
    final env = selected.single;
    if (release && env == AppEnvironment.dev) {
      throw StateError('Release requires staging or production configuration.');
    }
    final value = apiUrl.isEmpty && env == AppEnvironment.dev
        ? 'http://10.0.2.2:8080/api/v1'
        : apiUrl;
    final uri = Uri.tryParse(value);
    if (value.trim() != value ||
        uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.path.replaceFirst(RegExp(r'/+$'), '') != '/api/v1') {
      throw StateError(
        'API_BASE_URL must be an absolute API URL ending in /api/v1.',
      );
    }
    final host = uri.host.toLowerCase();
    if (env != AppEnvironment.dev &&
        (uri.scheme != 'https' ||
            host == 'localhost' ||
            host.endsWith('.localhost') ||
            host.startsWith('127.') ||
            [
              '::1',
              '[::1]',
              '0.0.0.0',
              '10.0.2.2',
              '10.0.3.2',
            ].contains(host))) {
      throw StateError(
        'Staging/production require HTTPS outside localhost/emulator.',
      );
    }
    return AppConfiguration._(env, value.replaceFirst(RegExp(r'/+$'), ''));
  }

  String get refreshStorageKey => environment == AppEnvironment.dev
      ? 'neora_refresh_token'
      : 'neora_refresh_token_${environment.name}';
}
