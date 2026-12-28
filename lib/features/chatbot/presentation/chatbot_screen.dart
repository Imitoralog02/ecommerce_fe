import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/navigation/app_router.dart';
import '../../../core/navigation/guest_access.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../../orders/presentation/views/order_history_screen.dart';
import '../../product_detail/presentation/widgets/size_guide_sheet.dart';
import '../../profile/presentation/views/profile_screen.dart';
import '../../shop/presentation/views/shop_screen.dart';
import '../../support/presentation/views/help_center_screen.dart';
import '../../wallet/presentation/views/neora_rewards_screen.dart';
import '../../wallet/presentation/views/voucher_wallet_screen.dart';
import '../domain/chatbot_repository.dart';
import 'chatbot_viewmodel.dart';

class ChatbotScreen extends ConsumerStatefulWidget {
  const ChatbotScreen({super.key, this.onOpenShop, this.onOpenAccount});
  final VoidCallback? onOpenShop, onOpenAccount;

  @override
  ConsumerState<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends ConsumerState<ChatbotScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? prompt]) {
    final accepted = ref
        .read(chatbotViewModelProvider.notifier)
        .send(prompt ?? _text.text);
    if (accepted && prompt == null) _text.clear();
  }

  void _open(ChatbotDestination destination) {
    if (destination == ChatbotDestination.sizeGuide) {
      SizeGuideSheet.show(context);
      return;
    }
    if (destination == ChatbotDestination.shop && widget.onOpenShop != null) {
      widget.onOpenShop!();
      return;
    }
    if (destination != ChatbotDestination.shop &&
        destination != ChatbotDestination.help &&
        !requireLogin(context, ref)) {
      return;
    }
    if (destination == ChatbotDestination.account &&
        widget.onOpenAccount != null) {
      widget.onOpenAccount!();
      return;
    }
    final Widget screen = switch (destination) {
      ChatbotDestination.shop => const ShopScreen(),
      ChatbotDestination.orders => const OrderHistoryScreen(),
      ChatbotDestination.returns => const OrderHistoryScreen(
        initialTabIndex: 4,
      ),
      ChatbotDestination.vouchers => const VoucherWalletScreen(),
      ChatbotDestination.wallet => const NeoraWalletScreen(),
      ChatbotDestination.coins => const NeoraCoinsScreen(),
      ChatbotDestination.account => const ProfileScreen(),
      _ => const HelpCenterScreen(),
    };
    Navigator.push(context, AppRouter.page(builder: (_) => screen));
  }

  Future<void> _newConversation() async {
    final state = ref.read(chatbotViewModelProvider);
    if (state.messages.length == 1) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bắt đầu hội thoại mới?'),
        content: const Text(
          'Nội dung hội thoại hiện tại sẽ được xóa khỏi màn hình này.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Giữ lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Bắt đầu mới'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      ref.read(chatbotViewModelProvider.notifier).clear();
      _text.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(chatbotViewModelProvider);
    ref.listen(
      authViewModelProvider.select(
        (auth) => (auth.isAuthenticated, auth.email),
      ),
      (previous, next) {
        if (previous != next) _text.clear();
      },
    );
    ref.listen(chatbotViewModelProvider, (previous, next) {
      if (previous == next) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    });
    return Scaffold(
      appBar: AppBar(
        toolbarHeight:
            56 + (MediaQuery.textScalerOf(context).scale(12) - 12) * 2,
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.softPeach,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.smart_toy_outlined,
                color: AppColors.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Trợ lý NÉORA', style: AppTypography.sectionHeader),
                  Text('AI từ Google Gemini', style: AppTypography.bodySmall),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _newConversation,
            tooltip: 'Hội thoại mới',
            icon: const Icon(Icons.edit_square, size: 21),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                key: const ValueKey('chatbot-messages'),
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  if (state.messages.length == 1) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.softPeach,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NÉORA ở đây\nđể giúp bạn.',
                            style: AppTypography.editorialHeadline,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Hỏi về sản phẩm, chọn size, đặt hàng và các tiện ích trong ứng dụng.',
                            style: AppTypography.body,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],
                  for (final message in state.messages) ...[
                    _ChatBubble(message: message, onOpen: _open),
                    const SizedBox(height: 14),
                  ],
                  if (state.messages.length == 1) ...[
                    const Text(
                      'BẠN CÓ THỂ HỎI',
                      style: AppTypography.architecturalCode,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ChatbotViewModel.prompts
                          .map(
                            (prompt) => ActionChip(
                              backgroundColor: AppColors.surface,
                              label: Text(
                                prompt.label,
                                style: const TextStyle(fontSize: 11),
                              ),
                              onPressed: () => _send(prompt.question),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Trợ lý AI có thể trả lời chưa chính xác. '
                      'Thông tin tại sản phẩm, thanh toán và đơn hàng là căn cứ xác nhận.',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                  if (state.isSending)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Semantics(
                        liveRegion: true,
                        child: const Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Đang soạn câu trả lời…',
                                style: AppTypography.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (state.error != null)
                    Container(
                      key: const ValueKey('chatbot-error'),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(state.error!, style: AppTypography.body),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            children: [
                              TextButton.icon(
                                onPressed: ref
                                    .read(chatbotViewModelProvider.notifier)
                                    .retry,
                                icon: const Icon(Icons.refresh, size: 18),
                                label: const Text('Thử lại'),
                              ),
                              TextButton(
                                onPressed: () => _open(ChatbotDestination.help),
                                child: const Text('Trợ giúp'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Material(
              color: AppColors.surface,
              child: SafeArea(
                top: false,
                child: Padding(
                  key: const ValueKey('chatbot-composer'),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('chatbot-input'),
                              controller: _text,
                              minLines: 1,
                              maxLines: 3,
                              maxLength: ChatbotViewModel.maxMessageLength,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Hỏi NÉORA điều bạn cần…',
                                counterText: '',
                                hintStyle: const TextStyle(fontSize: 12),
                                filled: true,
                                fillColor: AppColors.background,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: const BorderSide(
                                    color: AppColors.cardBorder,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            key: const ValueKey('chatbot-send'),
                            tooltip: 'Gửi tin nhắn',
                            onPressed:
                                state.isSending || _text.text.trim().isEmpty
                                ? null
                                : () => _send(),
                            style: IconButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.arrow_upward_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      const Text(
                        'Tin nhắn gửi đến Gemini · Không gửi mật khẩu hoặc OTP.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.onOpen});
  final ChatbotMessage message;
  final ValueChanged<ChatbotDestination> onOpen;

  @override
  Widget build(BuildContext context) => Align(
    alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
    child: Container(
      key: ValueKey('chatbot-message-${message.id}'),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.sizeOf(context).width * .84,
      ),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: message.isUser ? AppColors.primary : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: message.isUser ? null : Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SelectableText(
            message.text,
            style: TextStyle(
              fontSize: 13,
              height: 1.55,
              color: message.isUser ? Colors.white : AppColors.textPrimary,
            ),
          ),
          if (message.actions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: message.actions
                  .map(
                    (action) => OutlinedButton(
                      onPressed: () => onOpen(action),
                      child: Text(
                        action.label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    ),
  );
}
