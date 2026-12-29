import '../../../../data/local/demo_preferences_store.dart';
import '../../domain/entities/payment_method_entities.dart';
import '../../domain/repositories/payment_methods_repository.dart';

class MockPaymentMethodsRepository implements PaymentMethodsRepository {
  MockPaymentMethodsRepository([this._store]) {
    final saved = _store?.read(_key);
    if (saved is! Map) return;
    try {
      final map = Map<String, dynamic>.from(saved);
      final legacy = map['version'] != 2;
      _state = PaymentMethodsState(
        cards: (map['cards'] as List)
            .map((value) {
              final card = Map<String, dynamic>.from(value as Map);
              return PaymentCardEntity(
                id: card['id'] as String,
                bankName: card['bankName'] as String,
                cardType: card['cardType'] as String,
                lastFour: card['lastFour'] as String,
                holderName: card['holderName'] as String,
                expiry: card['expiry'] as String,
                gradientValues: List<int>.from(card['gradientValues'] as List),
                isDefault: card['isDefault'] as bool,
              );
            })
            .where((card) => !legacy || !_isLegacySample(card))
            .toList(),
        momoLinked: !legacy && map['momoLinked'] == true,
        zalopayLinked: !legacy && map['zalopayLinked'] == true,
        deviceWalletEnabled: !legacy && map['deviceWalletEnabled'] == true,
      );
      if (legacy) saveState(_state);
    } catch (_) {
      // Invalid local data must not recreate a card or a linked wallet.
    }
  }

  static const _key = 'demo_payment_methods_v1';
  final DemoPreferencesStore? _store;
  PaymentMethodsState _state = const PaymentMethodsState();

  static bool _isLegacySample(PaymentCardEntity card) =>
      card.id == 'sample-card-4242' &&
      card.bankName == 'NÉORA Mock Bank' &&
      card.holderName == 'NEORA TEST' &&
      card.lastFour == '4242';

  @override
  PaymentMethodsState getState() => _state;

  @override
  void saveState(PaymentMethodsState state) {
    _state = state;
    _store?.write(_key, {
      'version': 2,
      'cards': state.cards
          .map(
            (card) => {
              'id': card.id,
              'bankName': card.bankName,
              'cardType': card.cardType,
              'lastFour': card.lastFour,
              'holderName': card.holderName,
              'expiry': card.expiry,
              'gradientValues': card.gradientValues,
              'isDefault': card.isDefault,
            },
          )
          .toList(),
      'momoLinked': state.momoLinked,
      'zalopayLinked': state.zalopayLinked,
      'deviceWalletEnabled': state.deviceWalletEnabled,
    });
  }
}
