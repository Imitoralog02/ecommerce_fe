import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/remote_repositories.dart';
import '../../home/di/home_providers.dart';
import '../domain/chatbot_repository.dart';

class RemoteChatbotRepository implements ChatbotRepository {
  const RemoteChatbotRepository(this.api);
  final ApiClient api;

  @override
  Future<ChatbotReply> reply(List<ChatbotMessage> conversation) async {
    final response = await api.post('/chatbot/messages', {
      'messages': conversation.map((message) => message.toJson()).toList(),
    }, auth: false);
    if (response is! Map ||
        response['answer'] is! String ||
        (response['answer'] as String).trim().isEmpty ||
        (response['answer'] as String).length > 6000) {
      throw const ApiException(
        502,
        'Chatbot chưa trả lời được. Vui lòng thử lại.',
      );
    }
    final codes = response['actions'] is List
        ? response['actions'] as List
        : const [];
    final actions = <ChatbotDestination>[];
    for (final code in codes) {
      for (final destination in ChatbotDestination.values) {
        if (destination.code == code && !actions.contains(destination)) {
          actions.add(destination);
        }
      }
    }
    return ChatbotReply(
      (response['answer'] as String).trim(),
      actions: actions.take(3).toList(),
    );
  }
}

class _UnconfiguredChatbot implements ChatbotRepository {
  @override
  Future<ChatbotReply> reply(List<ChatbotMessage> conversation) async =>
      throw const ApiException(
        503,
        'Trợ lý AI hiện chưa sẵn sàng.',
        'CHATBOT_NOT_CONFIGURED',
      );
}

final chatbotRepositoryProvider = Provider<ChatbotRepository>((ref) {
  final catalog = ref.watch(productRepositoryProvider);
  if (catalog is! RemoteProductRepository) return _UnconfiguredChatbot();
  final client = http.Client();
  ref.onDispose(client.close);
  return RemoteChatbotRepository(
    ApiClient(
      client: client,
      baseUrl: catalog.api.baseUrl,
      requestTimeout: const Duration(seconds: 50),
    ),
  );
});
