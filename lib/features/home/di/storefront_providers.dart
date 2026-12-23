import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_models.dart';
import '../../../core/network/remote_repositories.dart';
import 'home_providers.dart';

final catalogGalleryProvider = FutureProvider.autoDispose
    .family<List<String>?, String>((ref, id) async {
      final repository = ref.watch(productRepositoryProvider);
      if (repository is! RemoteProductRepository) return null;
      final photos = asList(
        await repository.api.get(
          '/products/${Uri.encodeComponent(id)}/images',
          auth: false,
        ),
      );
      return photos.cast<String>().toSet().toList();
    }, retry: (_, _) => null);

final storefrontBannersProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final repository = ref.watch(productRepositoryProvider);
      if (repository is! RemoteProductRepository) return [];
      return asList(
        await repository.api.get('/storefront/banners', auth: false),
      ).map(asMap).toList();
    }, retry: (_, _) => null);

final storefrontConfigProvider =
    FutureProvider.autoDispose<Map<String, dynamic>?>((ref) async {
      final repository = ref.watch(productRepositoryProvider);
      if (repository is! RemoteProductRepository) return null;
      return asMap(await repository.api.get('/storefront/config', auth: false));
    }, retry: (_, _) => null);
