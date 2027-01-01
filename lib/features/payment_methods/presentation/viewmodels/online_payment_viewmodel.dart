import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/network/api_client.dart';
import '../../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../di/online_payment_providers.dart';
import '../../domain/entities/online_payment.dart';

typedef PaymentBrowser = Future<bool> Function(Uri url);
final paymentBrowserProvider = Provider<PaymentBrowser>(
  (ref) =>
      (url) => launchUrl(url, mode: LaunchMode.externalApplication),
);

class OnlinePaymentState {
  const OnlinePaymentState({
    this.snapshot,
    this.loading = false,
    this.opening = false,
    this.error,
  });
  final OnlinePaymentSnapshot? snapshot;
  final bool loading, opening;
  final String? error;
}

class OnlinePaymentViewModel extends Notifier<OnlinePaymentState> {
  OnlinePaymentViewModel(this.orderId);
  final String orderId;
  int _generation = 0;

  @override
  OnlinePaymentState build() {
    ref.watch(onlinePaymentRepositoryProvider);
    ref.watch(
      authViewModelProvider.select(
        (auth) => (auth.isAuthenticated, auth.email),
      ),
    );
    final generation = ++_generation;
    Future.microtask(() {
      if (ref.mounted && generation == _generation) refresh();
    });
    return const OnlinePaymentState();
  }

  Future<void> refresh() async {
    if (state.loading || state.opening) return;
    final generation = _generation;
    final repository = ref.read(onlinePaymentRepositoryProvider);
    if (repository == null) {
      state = const OnlinePaymentState(
        error: 'Thanh toán online cần kết nối backend.',
      );
      return;
    }
    state = OnlinePaymentState(snapshot: state.snapshot, loading: true);
    try {
      final result = await repository.snapshot(orderId);
      if (!ref.mounted || generation != _generation) return;
      state = OnlinePaymentState(snapshot: result);
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = OnlinePaymentState(error: _message(error));
    }
  }

  Future<void> pay() async {
    if (state.loading || state.opening) return;
    final generation = _generation;
    final repository = ref.read(onlinePaymentRepositoryProvider);
    if (repository == null) return;
    state = OnlinePaymentState(snapshot: state.snapshot, opening: true);
    try {
      final owner = repository.session;
      // Re-check ownership, inventory, payment and provider readiness on every click.
      final latest = await repository.snapshot(orderId);
      if (!ref.mounted || generation != _generation) return;
      if (!latest.canPay(DateTime.now())) {
        state = OnlinePaymentState(snapshot: latest);
        return;
      }
      repository.checkSession(owner);
      final checkout = await repository.checkout(orderId);
      if (!ref.mounted || generation != _generation) return;
      repository.checkSession(owner);
      final opened = await ref.read(paymentBrowserProvider)(checkout.url);
      if (!ref.mounted || generation != _generation) return;
      repository.checkSession(owner);
      state = OnlinePaymentState(
        snapshot: latest,
        error: opened
            ? null
            : 'Không mở được trình duyệt. Bạn có thể thử lại trên chính đơn này.',
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = OnlinePaymentState(error: _message(error));
    }
  }

  String _message(Object error) => error is ApiException && error.status == 401
      ? 'Phiên đăng nhập đã thay đổi. Vui lòng mở lại đơn hàng.'
      : error is ApiException && error.status == 409
      ? 'Đơn chưa sẵn sàng hoặc lượt thanh toán đã kết thúc. Hãy kiểm tra lại trạng thái.'
      : 'Chưa xác minh được thanh toán. Kiểm tra kết nối rồi thử lại; không tạo đơn mới.';
}

final onlinePaymentViewModelProvider = NotifierProvider.autoDispose
    .family<OnlinePaymentViewModel, OnlinePaymentState, String>(
      OnlinePaymentViewModel.new,
    );
