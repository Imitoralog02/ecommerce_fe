import 'dart:io';

import 'package:ecommerce_fe/core/l10n/generated/app_localizations.dart';
import 'package:ecommerce_fe/core/network/api_models.dart';
import 'package:ecommerce_fe/data/local/demo_entity_codec.dart';
import 'package:ecommerce_fe/features/home/data/repositories/expanded_product_catalog.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/product_detail/presentation/views/product_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('all 33 products have three or four distinct bundled photographs', () {
    expect(MockProductRepository.mockCatalog.length, 33);
    expect(expandedProductCatalog.length, 25);
    final identities = <String>{};
    final photographs = <String>{};
    for (final product in MockProductRepository.mockCatalog) {
      expect(identities.add(product.id), isTrue);
    }
    for (final product in MockProductRepository.mockCatalog) {
      expect(product.galleryImagePaths.length, inInclusiveRange(3, 4));
      for (final path in product.galleryImagePaths) {
        expect(File(path).existsSync(), isTrue, reason: path);
        // Compare actual bytes, not just filenames: different URLs may return
        // the same photograph.
        expect(photographs.add(File(path).readAsBytesSync().join(',')), isTrue);
      }
      final restored = DemoEntityCodec.productFromJson(
        DemoEntityCodec.productToJson(product),
      );
      expect(restored.galleryImagePaths, product.galleryImagePaths);
      expect(product.copyWith(price: 1).imagePaths, product.imagePaths);
    }
    expect(photographs.length, 119);
  });

  test('API gallery uses bundled views and respects explicit image lists', () {
    final product = expandedProductCatalog.first;
    final json = DemoEntityCodec.productToJson(product)
      ..remove('imagePaths')
      ..['availableColors'] = ['#24374B'];
    expect(productFromApi(json).galleryImagePaths, product.galleryImagePaths);
    json['imagePaths'] = [
      product.imagePath,
      product.imagePath,
      '',
      'extra.webp',
    ];
    expect(productFromApi(json).galleryImagePaths, [
      product.imagePath,
      'extra.webp',
    ]);
    final legacy = DemoEntityCodec.productFromJson(
      DemoEntityCodec.productToJson(product)..remove('imagePaths'),
    );
    expect(legacy.galleryImagePaths, product.galleryImagePaths);
  });

  test(
    'all eight original galleries resolve from API and old saved snapshots',
    () {
      for (final product in MockProductRepository.mockCatalog.take(8)) {
        final json = DemoEntityCodec.productToJson(product)
          ..['availableColors'] = ['#FFFFFF']
          ..remove('imagePaths');
        expect(
          productFromApi(json).galleryImagePaths,
          product.galleryImagePaths,
        );
        for (final images in [null, <String>[]]) {
          final saved = DemoEntityCodec.productToJson(product);
          if (images == null) {
            saved.remove('imagePaths');
          } else {
            saved['imagePaths'] = images;
          }
          final restored = DemoEntityCodec.productFromJson(saved);
          expect(restored.galleryImagePaths, product.galleryImagePaths);
          expect(restored.id, product.id);
          expect(restored.price, product.price);
        }
      }
    },
  );

  testWidgets('thumbnails and swipe select actual different photos', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final product = expandedProductCatalog.first;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductDetailScreen(product: product),
        ),
      ),
    );
    expect(find.text('1 / 4'), findsOneWidget);
    final gallery = find.byKey(const ValueKey('product-gallery'));
    String displayedPhoto() =>
        (tester
                    .widget<Image>(
                      find
                          .descendant(of: gallery, matching: find.byType(Image))
                          .hitTestable()
                          .first,
                    )
                    .image
                as AssetImage)
            .assetName;
    expect(displayedPhoto(), product.galleryImagePaths[0]);
    await tester.tap(find.byKey(const ValueKey('product-thumbnail-1')));
    await tester.pumpAndSettle();
    expect(find.text('2 / 4'), findsOneWidget);
    expect(displayedPhoto(), product.galleryImagePaths[1]);
    await tester.drag(gallery, const Offset(-230, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 / 4'), findsOneWidget);
    expect(displayedPhoto(), product.galleryImagePaths[2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a product with only one photo has no repeated thumbnails', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductDetailScreen(
            product: MockProductRepository.mockCatalog.first.copyWith(
              imagePaths: const [],
            ),
          ),
        ),
      ),
    );
    expect(find.text('1 / 1'), findsOneWidget);
    expect(find.byKey(const ValueKey('product-thumbnail-0')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
