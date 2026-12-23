import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_models.dart';
import '../../../core/network/remote_repositories.dart';
import '../../home/di/home_providers.dart';

final supportApiRepositoryProvider = Provider<RemoteSupportRepository?>((ref) {
  final products = ref.watch(productRepositoryProvider);
  return products is RemoteProductRepository
      ? RemoteSupportRepository(products.api)
      : null;
});

class RemoteSupportRepository {
  RemoteSupportRepository(this.api);
  final ApiClient api;
  Object get session => (api.userId, api.sessionVersion);
  Future<T> _owned<T>(Future<T> Function() action) async {
    if (api.userId == null) {
      throw const ApiException(401, 'Vui lòng đăng nhập.');
    }
    final owner = session;
    final result = await action();
    if (owner != session) {
      throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
    }
    return result;
  }

  Future<Map<String, dynamic>> list(int page) => _owned(
    () async =>
        asMap(await api.get('/support/tickets', query: {'page': '$page'})),
  );
  Future<Map<String, dynamic>> detail(String id) => _owned(
    () async =>
        asMap(await api.get('/support/tickets/${Uri.encodeComponent(id)}')),
  );
  Future<Map<String, dynamic>> create(Map<String, Object?> input, String key) =>
      _owned(
        () async => asMap(
          await api.post(
            '/support/tickets',
            input,
            headers: {'Idempotency-Key': key},
          ),
        ),
      );
  Future<Map<String, dynamic>> reply(String id, String body, String key) =>
      _owned(
        () async => asMap(
          await api.post(
            '/support/tickets/${Uri.encodeComponent(id)}/messages',
            {'body': body},
            headers: {'Idempotency-Key': key},
          ),
        ),
      );
  Future<Uint8List> photo(String id, String image) => _owned(
    () => api.getImageBytes(
      '/support/tickets/${Uri.encodeComponent(id)}/images/${Uri.encodeComponent(image)}',
    ),
  );
}
