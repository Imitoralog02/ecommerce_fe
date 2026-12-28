import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../auth/presentation/viewmodels/auth_viewmodel.dart';
import '../data/remote_chatbot_repository.dart';
import '../domain/chatbot_repository.dart';

class ChatbotState {
  const ChatbotState({
    required this.messages,
    this.isSending = false,
    this.error,
  });
  final List<ChatbotMessage> messages;
  final bool isSending;
  final String? error;
}

class ChatbotViewModel extends Notifier<ChatbotState> {
  static const maxMessageLength = 1000;
  static const prompts = [
    (label: 'Sản phẩm', question: 'NÉORA có những sản phẩm gì?'),
    (label: 'Chọn size', question: 'Làm sao chọn size phù hợp?'),
    (label: 'Giao hàng', question: 'Phí giao hàng được tính thế nào?'),
    (label: 'Mã voucher', question: 'Làm sao dùng mã voucher?'),
    (label: 'Ví NÉORA', question: 'Kích hoạt Ví NÉORA thế nào?'),
    (label: 'NÉORA Xu', question: 'Điểm danh nhận bao nhiêu xu?'),
  ];
  static const _welcome = ChatbotMessage(
    id: 0,
    text:
        'Chào bạn! Mình là trợ lý AI của NÉORA. Bạn muốn tìm sản phẩm, chọn size, '
        'hỏi về đơn hàng, voucher hay các tiện ích của NÉORA?',
  );
  int _revision = 0;
  int _nextId = 1;

  @override
  ChatbotState build() {
    ref.watch(chatbotRepositoryProvider);
    ref.watch(
      authViewModelProvider.select(
        (state) => (state.isAuthenticated, state.email),
      ),
    );
    _revision++;
    ref.onDispose(() => _revision++);
    return const ChatbotState(messages: [_welcome]);
  }

  bool send(String value) {
    final text = value.trim();
    if (state.isSending || text.isEmpty || text.length > maxMessageLength) {
      return false;
    }
    var messages = [
      ...state.messages,
      ChatbotMessage(id: _nextId++, text: text, isUser: true),
    ];
    if (messages.length > 79) {
      messages = [_welcome, ...messages.skip(messages.length - 78)];
    }
    state = ChatbotState(messages: messages, isSending: true);
    unawaited(_request());
    return true;
  }

  void retry() {
    if (state.isSending || state.error == null || !state.messages.last.isUser) {
      return;
    }
    state = ChatbotState(messages: state.messages, isSending: true);
    unawaited(_request());
  }

  void clear() {
    _revision++;
    state = const ChatbotState(messages: [_welcome]);
  }

  Future<void> _request() async {
    final revision = ++_revision;
    final turns = state.messages.where((message) => message.id != 0).toList();
    var history = turns
        .skip((turns.length - 9).clamp(0, turns.length))
        .toList();
    while (history.isNotEmpty && !history.first.isUser) {
      history = history.skip(1).toList();
    }
    try {
      final reply = await ref.read(chatbotRepositoryProvider).reply(history);
      if (!ref.mounted || revision != _revision) return;
      state = ChatbotState(
        messages: [
          ...state.messages,
          ChatbotMessage(
            id: _nextId++,
            text: reply.answer,
            actions: reply.actions,
          ),
        ],
      );
    } catch (error) {
      if (!ref.mounted || revision != _revision) return;
      final message = switch (error) {
        ApiException(code: 'CHATBOT_NOT_CONFIGURED') =>
          'Trợ lý AI chưa được bật. '
              'Bạn có thể mở Trung tâm trợ giúp trong lúc chờ.',
        ApiException(status: 429) =>
          'Bạn đang gửi câu hỏi quá nhanh. Vui lòng đợi một chút rồi thử lại.',
        _ =>
          'Chưa kết nối được với trợ lý AI. Vui lòng thử lại hoặc mở Trung tâm trợ giúp.',
      };
      state = ChatbotState(messages: state.messages, error: message);
    }
  }
}

final chatbotViewModelProvider =
    NotifierProvider<ChatbotViewModel, ChatbotState>(ChatbotViewModel.new);
