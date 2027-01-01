import 'package:ecommerce_fe/core/theme/app_theme.dart';
import 'package:ecommerce_fe/data/local/demo_preferences_store.dart';
import 'package:ecommerce_fe/features/home/data/repositories/mock_product_repository.dart';
import 'package:ecommerce_fe/features/payment_methods/data/repositories/mock_payment_methods_repository.dart';
import 'package:ecommerce_fe/features/payment_methods/presentation/views/payment_methods_screen.dart';
import 'package:ecommerce_fe/features/search/data/repositories/mock_search_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _legacySearches = [
  'Đầm hoa midi',
  'Hoodie lavender',
  'Túi da khoá vàng',
  'Sneaker trắng',
];

Map<String, Object> _card(String id, {bool sample = false}) => {
  'id': id,
  'bankName': sample ? 'NÉORA Mock Bank' : 'User-entered bank',
  'cardType': 'Visa',
  'lastFour': '4242',
  'holderName': sample ? 'NEORA TEST' : 'USER',
  'expiry': '12/30',
  'gradientValues': [0xFF111111, 0xFF222222],
  'isDefault': false,
};

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'search starts empty and only records user queries across restarts',
    () async {
      final store = DemoPreferencesStore(await SharedPreferences.getInstance());
      final first = MockSearchRepository(MockProductRepository(), store);
      expect(first.loadSuggestions().recentSearches, isEmpty);
      expect(first.loadSuggestions().trendingSearches, isEmpty);
      first.saveRecentSearches(_legacySearches);
      expect(
        MockSearchRepository(
          MockProductRepository(),
          store,
        ).loadSuggestions().recentSearches,
        _legacySearches,
      );
      first.saveRecentSearches([]);
      expect(
        MockSearchRepository(
          MockProductRepository(),
          store,
        ).loadSuggestions().recentSearches,
        isEmpty,
      );
    },
  );

  test(
    'legacy search cleanup removes only the complete default suffix',
    () async {
      final store = DemoPreferencesStore(await SharedPreferences.getInstance());
      store.write('demo_recent_searches_v1', ['Áo linen', ..._legacySearches]);
      final migrated = MockSearchRepository(MockProductRepository(), store);
      expect(migrated.loadSuggestions().recentSearches, ['Áo linen']);
      expect(store.read('demo_recent_searches_v1'), ['Áo linen']);
      expect(
        MockSearchRepository(
          MockProductRepository(),
          store,
        ).loadSuggestions().recentSearches,
        ['Áo linen'],
      );
    },
  );

  test('a real saved query matching an old sample is preserved', () async {
    final store = DemoPreferencesStore(await SharedPreferences.getInstance());
    store.write('demo_recent_searches_v1', ['Sneaker trắng', 'Áo linen']);
    expect(
      MockSearchRepository(
        MockProductRepository(),
        store,
      ).loadSuggestions().recentSearches,
      ['Sneaker trắng', 'Áo linen'],
    );
  });

  test(
    'payment state never seeds cards or linked wallets, including invalid data',
    () async {
      final store = DemoPreferencesStore(await SharedPreferences.getInstance());
      for (final invalid in [
        null,
        {'cards': 'invalid'},
      ]) {
        if (invalid != null) store.write('demo_payment_methods_v1', invalid);
        final state = MockPaymentMethodsRepository(store).getState();
        expect(state.cards, isEmpty);
        expect(state.momoLinked, isFalse);
        expect(state.zalopayLinked, isFalse);
        expect(state.deviceWalletEnabled, isFalse);
      }
    },
  );

  test(
    'legacy card cleanup preserves user entries with the same last four digits',
    () async {
      final preferences = await SharedPreferences.getInstance();
      final store = DemoPreferencesStore(preferences);
      await preferences.setString(
        'demo_wallet_v1_user_owner',
        'existing-wallet',
      );
      store.write('demo_payment_methods_v1', {
        'cards': [_card('sample-card-4242', sample: true), _card('user-card')],
        'momoLinked': true,
        'zalopayLinked': true,
        'deviceWalletEnabled': true,
      });
      final repository = MockPaymentMethodsRepository(store);
      final state = repository.getState();
      expect(state.cards.map((card) => card.id), ['user-card']);
      expect(state.momoLinked, isFalse);
      expect(state.zalopayLinked, isFalse);
      expect(state.deviceWalletEnabled, isFalse);
      expect(
        MockPaymentMethodsRepository(store).getState().cards.single.id,
        'user-card',
      );
      repository.saveState(state.copyWith(momoLinked: true));
      expect(MockPaymentMethodsRepository(store).getState().momoLinked, isTrue);
      expect(
        preferences.getString('demo_wallet_v1_user_owner'),
        'existing-wallet',
      );
    },
  );

  for (final config in [
    (width: 390.0, scale: 1.0),
    (width: 320.0, scale: 2.0),
  ]) {
    testWidgets(
      'payment screen shows available COD without fake linking at ${config.width}',
      (tester) async {
        tester.view.physicalSize = Size(config.width, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(config.scale)),
                child: child!,
              ),
              home: const PaymentMethodsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Thanh toán khi nhận hàng (COD)'), findsOneWidget);
        expect(find.text('THÊM THẺ THANH TOÁN'), findsNothing);
        expect(find.textContaining('4242'), findsNothing);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(Switch), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
