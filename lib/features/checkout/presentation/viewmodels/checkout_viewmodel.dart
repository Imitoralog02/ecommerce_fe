import 'dart:async';
import 'dart:convert';
import '../../../payment_methods/di/online_payment_providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../address/di/address_providers.dart';
import '../../../cart/di/cart_providers.dart';
import '../../../cart/domain/entities/cart_snapshot.dart';
import '../../../cart/domain/services/cart_pricing.dart';
import '../../../cart/presentation/viewmodels/cart_viewmodel.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../orders/presentation/viewmodels/order_viewmodel.dart';
import '../../../payment_methods/presentation/viewmodels/payment_methods_viewmodel.dart';
import '../../../wallet/di/wallet_providers.dart';
import '../../../wallet/presentation/viewmodels/wallet_viewmodel.dart';
import '../../di/checkout_providers.dart';
import '../../domain/entities/checkout_selection.dart';
import '../../domain/usecases/place_order_use_case.dart';
import '../../../../core/network/remote_repositories.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/checkout_quote.dart';
import '../../domain/entities/promotion_offer.dart';
export '../../di/checkout_providers.dart';

class CheckoutState {
  final CheckoutQuote? serverQuote;
  final String? couponCode;
  final List<PromotionOffer> offers;
  final ShippingType shippingType;
  final PaymentType paymentType;
  final double shippingFee;
  final bool isProcessing;
  final bool isQuoting;
  final bool isLoadingOffers;
  final String? offersError;
  final String? errorMessage;

  const CheckoutState({
    this.serverQuote,
    this.couponCode,
    this.offers = const [],
    this.shippingType = ShippingType.express,
    this.paymentType = PaymentType.cashOnDelivery,
    this.shippingFee = 30000,
    this.isProcessing = false,
    this.isQuoting = false,
    this.isLoadingOffers = false,
    this.offersError,
    this.errorMessage,
  });

  CheckoutState copyWith({
    CheckoutQuote? serverQuote,
    bool clearServerQuote = false,
    String? couponCode,
    bool clearCouponCode = false,
    List<PromotionOffer>? offers,
    ShippingType? shippingType,
    PaymentType? paymentType,
    double? shippingFee,
    bool? isProcessing,
    bool? isQuoting,
    bool? isLoadingOffers,
    String? offersError,
    bool clearOffersError = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CheckoutState(
      serverQuote: clearServerQuote ? null : serverQuote ?? this.serverQuote,
      couponCode: clearCouponCode ? null : couponCode ?? this.couponCode,
      offers: offers ?? this.offers,
      shippingType: shippingType ?? this.shippingType,
      paymentType: paymentType ?? this.paymentType,
      shippingFee: shippingFee ?? this.shippingFee,
      isProcessing: isProcessing ?? this.isProcessing,
      isQuoting: isQuoting ?? this.isQuoting,
      isLoadingOffers: isLoadingOffers ?? this.isLoadingOffers,
      offersError: clearOffersError ? null : offersError ?? this.offersError,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CheckoutViewModel extends Notifier<CheckoutState> {
  int _quoteGeneration = 0;
  int _offersGeneration = 0;
  @override
  CheckoutState build() {
    return const CheckoutState();
  }

  List<String> _selectedServerIds() {
    final items = ref.read(cartViewModelProvider).selectedItems;
    if (items.isEmpty) {
      throw const PlaceOrderException(PlaceOrderFailure.emptyCart);
    }
    if (items.any((item) => item.serverId == null)) {
      throw const ApiException(
        409,
        'Vui lòng tải lại giỏ hàng trước khi thanh toán.',
      );
    }
    return items.map((item) => item.serverId!).toList();
  }

  void setShipping(ShippingType type) {
    if (state.isProcessing) return;
    final fee = CheckoutSelection(
      shippingType: type,
      paymentType: state.paymentType,
    ).shippingFee;
    state = state.copyWith(
      shippingType: type,
      shippingFee: fee,
      clearServerQuote: true,
    );
    refreshQuote();
  }

  void setPayment(PaymentType type) {
    if (state.isProcessing) return;
    if (ref.read(checkoutRepositoryProvider) is RemoteCheckoutRepository &&
        type != PaymentType.cashOnDelivery &&
        (type != PaymentType.sepay ||
            ref
                    .read(availablePaymentMethodsProvider)
                    .asData
                    ?.value
                    .productionAvailable !=
                true)) {
      return;
    }
    if (type == PaymentType.sepay &&
        ref.read(checkoutRepositoryProvider) is! RemoteCheckoutRepository) {
      return;
    }
    state = state.copyWith(paymentType: type);
  }

  Future<void> loadOffers() async {
    final generation = ++_offersGeneration;
    final context = offersContext;
    final shipping = state.shippingType;
    final repository = ref.read(checkoutRepositoryProvider);
    state = state.copyWith(
      isLoadingOffers: true,
      offers: [],
      clearOffersError: true,
    );
    try {
      final cart = ref.read(cartViewModelProvider);
      final applicable = <PromotionOffer>[];
      if (cart.selectedItems.isNotEmpty && !cart.hasSelectedUnavailableItems) {
        if (repository is RemoteCheckoutRepository) {
          final ids = _selectedServerIds();
          final offers = await repository.loadPromotions();
          if (!ref.mounted || generation != _offersGeneration) return;
          if (offers.isNotEmpty) {
            final base = await repository.quote(shipping, cartItemIds: ids);
            final subtotal = (base['subtotal'] as num).toDouble();
            for (final offer in offers) {
              if (!ref.mounted || generation != _offersGeneration) return;
              if (!offer.available ||
                  offer.remainingUses == 0 ||
                  offer.minSubtotal > subtotal ||
                  (offer.endsAt != null &&
                      !DateTime.now().isBefore(offer.endsAt!))) {
                continue;
              }
              try {
                final quote = await repository.quote(
                  shipping,
                  couponCode: offer.code,
                  cartItemIds: ids,
                );
                final discount = (quote['discount'] as num).toDouble();
                if (discount > 0) applicable.add(offer.withPreview(discount));
              } on ApiException catch (error) {
                if (error.status != 400 && error.status != 409) rethrow;
              }
            }
          }
        } else {
          final wallet = ref.read(walletRepositoryProvider).load();
          final firstOrder = !ref
              .read(orderViewModelProvider)
              .orders
              .any((order) => order.isUserPlaced);
          for (final voucher in wallet.vouchers) {
            final result = CartPricing.evaluate(
              voucher.code,
              subtotal: cart.subtotal,
              items: cart.selectedItems,
              voucher: voucher,
              memberTier: wallet.memberTier,
              firstOrder: firstOrder,
              isExpressShipping: shipping == ShippingType.express,
              shippingFee: state.shippingFee,
              requireShippingBenefit: true,
            );
            if (!result.isValid) continue;
            applicable.add(
              PromotionOffer(
                code: voucher.code,
                title: voucher.title,
                type: 'LOCAL',
                value: 0,
                minSubtotal: voucher.minOrderValue,
                available: true,
                remainingUses: 1,
                previewDiscount: result.itemDiscount + result.shippingDiscount,
                benefitLabel: result.coinReward > 0
                    ? 'Hoàn ${result.coinReward} xu'
                    : result.giftDescription,
                conditions: voucher.description,
              ),
            );
          }
        }
      }
      if (!ref.mounted || generation != _offersGeneration) return;
      if (context != offersContext) return loadOffers();
      applicable.sort((a, b) => b.previewDiscount.compareTo(a.previewDiscount));
      state = state.copyWith(
        offers: applicable,
        isLoadingOffers: false,
        clearOffersError: true,
      );
    } catch (_) {
      if (ref.mounted && generation == _offersGeneration) {
        state = state.copyWith(
          isLoadingOffers: false,
          offers: [],
          offersError: 'Không tải được ưu đãi phù hợp. Vui lòng thử lại.',
        );
      }
    }
  }

  String get offersContext => jsonEncode([
    state.shippingType.name,
    for (final item in ref.read(cartViewModelProvider).selectedItems)
      [
        item.serverId,
        item.selectionKey,
        item.quantity,
        item.revision,
        item.product.price,
        item.available,
      ],
  ]);

  Future<bool> applyCoupon(String input) async {
    if (state.isProcessing) return false;
    final repository = ref.read(checkoutRepositoryProvider);
    final code = input.trim().toUpperCase();
    if (repository is! RemoteCheckoutRepository) {
      final cart = ref.read(cartViewModelProvider);
      final wallet = ref.read(walletRepositoryProvider).load();
      if (code.isEmpty) {
        ref.read(cartViewModelProvider.notifier).removeCoupon();
        state = state.copyWith(clearError: true);
        return true;
      }
      final result = CartPricing.evaluate(
        code,
        subtotal: cart.subtotal,
        items: cart.selectedItems,
        voucher: wallet.vouchers
            .where((voucher) => voucher.code == code)
            .firstOrNull,
        memberTier: wallet.memberTier,
        firstOrder: !ref
            .read(orderViewModelProvider)
            .orders
            .any((order) => order.isUserPlaced),
        isExpressShipping: state.shippingType == ShippingType.express,
        shippingFee: state.shippingFee,
        requireShippingBenefit: true,
      );
      final applied =
          result.isValid &&
          ref.read(cartViewModelProvider.notifier).applyCoupon(code);
      state = state.copyWith(
        errorMessage: applied ? null : result.reason,
        clearError: applied,
      );
      return applied;
    }
    if (code.isEmpty) {
      state = state.copyWith(
        clearCouponCode: true,
        clearServerQuote: true,
        clearError: true,
      );
      await refreshQuote();
      return ref.mounted && state.serverQuote != null;
    }
    final generation = ++_quoteGeneration;
    state = state.copyWith(isQuoting: true, clearServerQuote: true);
    try {
      final data = await repository.quote(
        state.shippingType,
        couponCode: code,
        cartItemIds: _selectedServerIds(),
      );
      if (!ref.mounted || generation != _quoteGeneration) return false;
      state = state.copyWith(
        couponCode: code,
        isQuoting: false,
        clearError: true,
        serverQuote: CheckoutQuote(
          subtotal: (data['subtotal'] as num).toDouble(),
          shippingFee: (data['shippingFee'] as num).toDouble(),
          discount: (data['discount'] as num).toDouble(),
          total: (data['total'] as num).toDouble(),
          fingerprint: data['quoteFingerprint'] as String?,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (ref.mounted && generation == _quoteGeneration) {
        state = state.copyWith(isQuoting: false, errorMessage: error.message);
      }
      if (ref.mounted && generation == _quoteGeneration) await refreshQuote();
      return false;
    } catch (_) {
      if (ref.mounted && generation == _quoteGeneration) {
        state = state.copyWith(
          isQuoting: false,
          errorMessage: 'Không tải được báo giá. Vui lòng thử lại.',
        );
      }
      if (ref.mounted && generation == _quoteGeneration) await refreshQuote();
      return false;
    }
  }

  Future<void> refreshQuote() async {
    final repository = ref.read(checkoutRepositoryProvider);
    if (repository is! RemoteCheckoutRepository) return;
    final generation = ++_quoteGeneration;
    state = state.copyWith(isQuoting: true, clearServerQuote: true);
    final shipping = state.shippingType;
    try {
      final data = await repository.quote(
        shipping,
        couponCode: state.couponCode,
        cartItemIds: _selectedServerIds(),
      );
      if (ref.mounted &&
          generation == _quoteGeneration &&
          shipping == state.shippingType) {
        state = state.copyWith(
          isQuoting: false,
          serverQuote: CheckoutQuote(
            subtotal: (data['subtotal'] as num).toDouble(),
            shippingFee: (data['shippingFee'] as num).toDouble(),
            discount: (data['discount'] as num).toDouble(),
            total: (data['total'] as num).toDouble(),
            fingerprint: data['quoteFingerprint'] as String?,
          ),
        );
      }
    } catch (error) {
      if (ref.mounted && generation == _quoteGeneration) {
        final hadCoupon = state.couponCode != null;
        state = state.copyWith(
          isQuoting: false,
          clearServerQuote: true,
          clearCouponCode: hadCoupon,
          errorMessage: error is ApiException
              ? error.message
              : 'Không tải được báo giá. Vui lòng thử lại.',
        );
        if (hadCoupon) unawaited(refreshQuote());
      }
    }
  }

  void _refreshCartAfterOrder(OrderEntity order) {
    final cart = ref.read(cartViewModelProvider.notifier);
    // Online PENDING must keep the cart. Only the backend consumes it after payment.
    if (order.isOnlinePayment) {
      unawaited(cart.refreshFromServer());
    } else {
      unawaited(
        cart.reconcilePurchasedItems(order.items.map((item) => item.serverId)),
      );
    }
  }

  Future<OrderEntity?> resolvePendingOrder() async {
    if (state.isProcessing) return null;
    final repository = ref.read(checkoutRepositoryProvider);
    if (repository is! RemoteCheckoutRepository) return null;
    state = state.copyWith(isProcessing: true, clearError: true);
    try {
      final order = await repository.resolvePendingOrder();
      if (!ref.mounted) return null;
      if (order == null) {
        await ref.read(cartViewModelProvider.notifier).refreshFromServer();
        if (!ref.mounted) return null;
        state = state.copyWith(
          errorMessage:
              'Chưa có đơn hàng được tạo. Giỏ hàng vẫn được giữ; bạn có thể kiểm tra và đặt lại.',
        );
        return null;
      }
      ref.read(orderViewModelProvider.notifier).addOrder(order);
      ref.read(orderViewModelProvider.notifier).refresh();
      if (order.status == OrderStatus.cancelled) {
        state = state.copyWith(
          errorMessage:
              'Đơn hàng trước đã bị hủy. Vui lòng kiểm tra lịch sử đơn.',
        );
        return null;
      }
      _refreshCartAfterOrder(order);
      return order;
    } catch (error) {
      if (ref.mounted) {
        state = state.copyWith(
          errorMessage: error is ApiException
              ? error.message
              : 'Chưa xác minh được kết quả đặt hàng. Vui lòng kiểm tra kết nối rồi thử lại.',
        );
      }
      return null;
    } finally {
      if (ref.mounted) state = state.copyWith(isProcessing: false);
    }
  }

  Future<OrderEntity?> placeOrder() async {
    if (state.isProcessing) return null;
    final confirmedQuote = state.serverQuote;
    state = state.copyWith(isProcessing: true, clearError: true);
    try {
      final checkoutRepository = ref.read(checkoutRepositoryProvider);
      final remote = checkoutRepository is RemoteCheckoutRepository;
      final checkoutOwner = remote ? checkoutRepository.api.userId : null;
      final checkoutSession = remote
          ? checkoutRepository.api.sessionVersion
          : null;
      if (checkoutRepository is RemoteCheckoutRepository) {
        final recovered = await checkoutRepository.recoverPendingOrder();
        if (recovered != null) {
          if (!ref.mounted) return null;
          ref.read(orderViewModelProvider.notifier).addOrder(recovered);
          ref.read(orderViewModelProvider.notifier).refresh();
          if (recovered.status == OrderStatus.cancelled) {
            state = state.copyWith(
              errorMessage:
                  'Đơn hàng trước đã bị hủy. Giỏ hàng vẫn được giữ; vui lòng kiểm tra lịch sử đơn.',
            );
            return null;
          }
          _refreshCartAfterOrder(recovered);
          return recovered;
        }
      }
      if (remote &&
          (state.isQuoting ||
              confirmedQuote?.fingerprint?.isNotEmpty != true)) {
        throw const PlaceOrderException(PlaceOrderFailure.quoteRequired);
      }
      final cartRepository = ref.read(cartRepositoryProvider);
      final selectedKeys = ref
          .read(cartViewModelProvider)
          .selectedItems
          .map((item) => item.selectionKey)
          .toSet();
      final addressRepository = ref.read(addressRepositoryProvider);
      final cart = remote && cartRepository is RemoteCartRepository
          ? await cartRepository.refresh()
          : cartRepository.load();
      if (!ref.mounted) return null;
      if (remote) {
        ref.read(cartViewModelProvider.notifier).acceptServerSnapshot(cart);
      }
      final selectedItems = cart.items
          .where((item) => selectedKeys.contains(item.selectionKey))
          .toList();
      if (selectedItems.length != selectedKeys.length) {
        throw const ApiException(
          409,
          'Sản phẩm đã chọn đã thay đổi. Vui lòng kiểm tra lại giỏ hàng.',
        );
      }
      final addresses = remote && addressRepository is RemoteAddressRepository
          ? await addressRepository.refresh()
          : addressRepository.load();
      if (remote &&
          state.paymentType != PaymentType.cashOnDelivery &&
          state.paymentType != PaymentType.sepay) {
        throw const PlaceOrderException(PlaceOrderFailure.paymentUnavailable);
      }
      if (remote && state.paymentType == PaymentType.sepay) {
        final available = await ref
            .read(onlinePaymentRepositoryProvider)!
            .methods();
        if (!ref.mounted) return null;
        if (!available.productionAvailable) {
          ref.invalidate(availablePaymentMethodsProvider);
          throw const ApiException(
            503,
            'Thanh toán SePay chưa sẵn sàng. Vui lòng chọn COD hoặc thử lại sau.',
          );
        }
      }
      final paymentMethods = ref.read(paymentMethodsViewModelProvider);
      final selectedCard =
          paymentMethods.cards.where((card) => card.isDefault).firstOrNull ??
          paymentMethods.cards.firstOrNull;
      if (remote &&
          (checkoutOwner != checkoutRepository.api.userId ||
              checkoutSession != checkoutRepository.api.sessionVersion)) {
        throw const ApiException(401, 'Phiên đăng nhập đã thay đổi.');
      }
      final order = await ref.read(placeOrderUseCaseProvider)(
        cart: CartSnapshot(
          items: selectedItems,
          appliedCoupon: cart.appliedCoupon,
          shippingFee: cart.shippingFee,
        ),
        addressBook: addresses,
        selection: CheckoutSelection(
          shippingType: state.shippingType,
          paymentType: state.paymentType,
          paymentCardLastFour: state.paymentType == PaymentType.creditCard
              ? selectedCard?.lastFour
              : null,
        ),
        paymentMethods: paymentMethods,
        wallet: ref.read(walletRepositoryProvider).load(),
        serverPricing: remote,
        serverCouponCode: state.couponCode,
        serverQuote: remote ? confirmedQuote : null,
        firstOrder: !ref
            .read(orderViewModelProvider)
            .orders
            .any((order) => order.isUserPlaced),
      );
      if (!ref.mounted) return null;
      if (remote && order.status == OrderStatus.cancelled) {
        state = state.copyWith(
          errorMessage:
              'Đơn hàng bị hủy do không đủ tồn kho. Giỏ hàng vẫn được giữ.',
        );
        return null;
      }
      ref.read(orderViewModelProvider.notifier).addOrder(order);
      if (!remote) {
        ref
            .read(walletViewModelProvider.notifier)
            .completeOrderVoucher(order.id, order.couponCode, order.coinReward);
        ref
            .read(cartViewModelProvider.notifier)
            .removePurchasedItems(order.items);
      } else {
        ref.read(orderViewModelProvider.notifier).refresh();
        _refreshCartAfterOrder(order);
      }
      return order;
    } on PlaceOrderException catch (error) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        errorMessage: switch (error.failure) {
          PlaceOrderFailure.emptyCart => 'Giỏ hàng đang trống.',
          PlaceOrderFailure.unavailableItems =>
            'Vui lòng xóa sản phẩm không còn bán trước khi đặt hàng.',
          PlaceOrderFailure.quoteRequired =>
            'Vui lòng tải báo giá và xác nhận lại trước khi đặt hàng.',
          PlaceOrderFailure.missingAddress =>
            'Vui lòng chọn địa chỉ giao hàng.',
          PlaceOrderFailure.invalidCoupon =>
            'Mã ưu đãi không còn hợp lệ. Vui lòng kiểm tra lại giỏ hàng.',
          PlaceOrderFailure.paymentUnavailable =>
            'Phương thức thanh toán chưa được thiết lập.',
        },
      );
      return null;
    } on ApiException catch (error) {
      if (!ref.mounted) return null;
      if (error.status == 409) {
        await ref.read(cartViewModelProvider.notifier).refreshFromServer();
        if (!ref.mounted) return null;
        await refreshQuote();
        if (!ref.mounted) return null;
        state = state.copyWith(
          errorMessage:
              'Giỏ hàng hoặc báo giá đã thay đổi. Vui lòng kiểm tra và nhấn đặt hàng lại để xác nhận.',
        );
      } else {
        state = state.copyWith(errorMessage: error.message);
      }
      return null;
    } catch (_) {
      if (!ref.mounted) return null;
      state = state.copyWith(
        errorMessage:
            'Chưa xác minh được kết quả đặt hàng. Vui lòng kiểm tra kết nối rồi thử lại; ứng dụng sẽ tra cứu đơn cũ trước.',
      );
      return null;
    } finally {
      if (ref.mounted) state = state.copyWith(isProcessing: false);
    }
  }
}

final checkoutViewModelProvider =
    NotifierProvider<CheckoutViewModel, CheckoutState>(() {
      return CheckoutViewModel();
    });
