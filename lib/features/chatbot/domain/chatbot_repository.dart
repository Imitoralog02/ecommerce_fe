enum ChatbotDestination {
  shop('SHOP', 'Khám phá sản phẩm'),
  orders('ORDERS', 'Xem đơn hàng'),
  vouchers('VOUCHERS', 'Kho voucher'),
  wallet('WALLET', 'Ví NÉORA'),
  coins('COINS', 'Điểm danh nhận xu'),
  help('HELP', 'Trung tâm trợ giúp'),
  account('ACCOUNT', 'Tài khoản của tôi'),
  sizeGuide('SIZE_GUIDE', 'Xem bảng size'),
  returns('RETURNS', 'Đổi trả hàng');

  const ChatbotDestination(this.code, this.label);
  final String code, label;
}

class ChatbotMessage {
  const ChatbotMessage({
    required this.id,
    required this.text,
    this.isUser = false,
    this.actions = const [],
  });

  final int id;
  final String text;
  final bool isUser;
  final List<ChatbotDestination> actions;

  Map<String, String> toJson() => {
    'role': isUser ? 'user' : 'assistant',
    'text': text,
  };
}

class ChatbotReply {
  const ChatbotReply(this.answer, {this.actions = const []});
  final String answer;
  final List<ChatbotDestination> actions;
}

abstract interface class ChatbotRepository {
  Future<ChatbotReply> reply(List<ChatbotMessage> conversation);
}
