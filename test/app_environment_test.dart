import 'package:ecommerce_fe/core/config/app_environment.dart';
import 'package:ecommerce_fe/core/network/api_client.dart';
import 'package:ecommerce_fe/core/widgets/public_product_image.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'dev keeps the current emulator URL, package session key and shared image origin',
    () {
      final config = AppConfiguration.resolve();
      expect(config.environment, AppEnvironment.dev);
      expect(config.apiBaseUrl, 'http://10.0.2.2:8080/api/v1');
      expect(config.refreshStorageKey, 'neora_refresh_token');
      expect(ApiClient().baseUrl, config.apiBaseUrl);
      expect(
        publicCatalogImageUrl('/api/v1/catalog-images/test'),
        'http://10.0.2.2:8080/api/v1/catalog-images/test',
      );
    },
  );
  test(
    'staging and production use explicit HTTPS APIs and separate session keys',
    () {
      for (final name in ['staging', 'production']) {
        final config = AppConfiguration.resolve(
          environment: name,
          flavor: name,
          apiUrl: 'https://$name.example.test/api/v1/',
          release: true,
        );
        expect(config.apiBaseUrl, 'https://$name.example.test/api/v1');
        expect(config.refreshStorageKey, 'neora_refresh_token_$name');
        expect(
          publicCatalogImageUrl(
            '/api/v1/catalog-images/photo',
            baseUrl: config.apiBaseUrl,
          ),
          'https://$name.example.test/api/v1/catalog-images/photo',
        );
      }
    },
  );
  test('non-dev rejects missing, insecure and local API configuration', () {
    for (final name in ['staging', 'production']) {
      for (final url in [
        '',
        'http://api.example.test/api/v1',
        'https://localhost/api/v1',
        'https://127.0.0.1/api/v1',
        'https://[::1]/api/v1',
        'https://10.0.2.2/api/v1',
      ]) {
        expect(
          () => AppConfiguration.resolve(environment: name, apiUrl: url),
          throwsStateError,
          reason: '$name: $url',
        );
      }
    }
  });
  test('all environments reject malformed or credential-bearing base URLs', () {
    for (final url in [
      'relative/api/v1',
      'https://api.example.test',
      'https://user:pass@api.example.test/api/v1',
      'https://api.example.test/api/v1?secret=x',
      'https://api.example.test/api/v1#part',
      ' https://api.example.test/api/v1',
    ]) {
      expect(() => AppConfiguration.resolve(apiUrl: url), throwsStateError);
    }
  });
  test(
    'mismatched flavor, unknown environment and dev release fail closed',
    () {
      expect(
        () => AppConfiguration.resolve(environment: 'prod'),
        throwsStateError,
      );
      expect(
        () =>
            AppConfiguration.resolve(environment: 'dev', flavor: 'production'),
        throwsStateError,
      );
      expect(() => AppConfiguration.resolve(release: true), throwsStateError);
    },
  );
}
