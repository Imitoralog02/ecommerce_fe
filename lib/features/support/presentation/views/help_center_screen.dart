import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/navigation/guest_access.dart';
import '../../data/remote_support_repository.dart';
import '../../../home/di/storefront_providers.dart';
import 'support_tickets_screen.dart';
import '../../../../core/widgets/bottom_action_panel.dart';
import 'package:flutter/material.dart';
import '../../../../core/navigation/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import 'live_chat_screen.dart';

class HelpCenterScreen extends ConsumerStatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  int? _expandedIndex;

  final List<Map<String, dynamic>> _categories = [
    {
      'icon': Icons.inventory_2_outlined,
      'title': 'Đơn hàng & Giao vận',
      'sub': 'Trạng thái đơn mẫu',
      'bg': AppColors.softPeach,
    },
    {
      'icon': Icons.swap_horiz_rounded,
      'title': 'Đổi trả & Hoàn tiền',
      'sub': 'Yêu cầu đổi trả mẫu',
      'bg': AppColors.liveGreenSoft,
    },
    {
      'icon': Icons.workspace_premium_outlined,
      'title': 'Hội viên & Điểm xu',
      'sub': 'Quyền lợi VIP, voucher',
      'bg': AppColors.studioGray,
    },
    {
      'icon': Icons.credit_card_outlined,
      'title': 'Thanh toán & Hoá đơn',
      'sub': 'Phương thức thanh toán mẫu',
      'bg': AppColors.warmSand,
    },
  ];

  final List<Map<String, String>> _faqs = [
    {
      'q': 'Làm thế nào để chọn size trang phục chuẩn xác?',
      'a':
          'Bạn có thể tham khảo bảng size tại từng sản phẩm hoặc thử phần chat tư vấn mẫu theo chiều cao và cân nặng. Bản demo chưa kết nối chuyên viên thật.',
    },
    {
      'q': 'Chính sách đổi trả 30 ngày hoạt động như thế nào?',
      'a':
          'Chính sách hiển thị trong bản demo là đổi trả trong 30 ngày với sản phẩm còn nguyên tem mác. Yêu cầu đổi trả hiện chỉ được lưu cục bộ, chưa gửi đến nhân viên hoặc đơn vị vận chuyển.',
    },
    {
      'q': 'Thời gian giao hàng tiêu chuẩn và giao hỏa tốc?',
      'a':
          'Trong bản demo, giao tiêu chuẩn dự kiến 2–3 ngày làm việc; giao hỏa tốc có thời gian dự kiến riêng khi đặt hàng. Phí giao và ưu đãi được hiển thị tại checkout trước khi xác nhận đơn.',
    },
    {
      'q': 'Làm sao để tích luỹ và sử dụng Xu NÉORA?',
      'a':
          'Mở Cá nhân → Tiện ích → NÉORA Xu để điểm danh nhận 100 xu mỗi ngày, tương đương 100đ demo. Xu lưu trên thiết bị, chưa dùng để rút tiền hoặc thanh toán đơn thật.',
    },
    {
      'q': 'Tôi có thể kiểm tra hàng trước khi trả tiền không?',
      'a':
          'Bản demo cho phép chọn hình thức trả tiền khi nhận hàng để thử luồng đặt đơn. Hiện chưa có giao nhận, đồng kiểm hoặc thu tiền thực tế.',
    },
  ];

  void _openDemoChat() {
    if (ref.read(supportApiRepositoryProvider) != null) {
      if (!requireLogin(context, ref)) return;
      Navigator.push(
        context,
        AppRouter.page(builder: (_) => const SupportTicketsScreen()),
      );
      return;
    }
    Navigator.push(
      context,
      AppRouter.page(builder: (_) => const LiveChatScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRemote = ref.watch(supportApiRepositoryProvider) != null;
    final config = ref.watch(storefrontConfigProvider).asData?.value;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        leading: Center(
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.cardBorder, width: 1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 16,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ),
        title: const Text(
          'Trung Tâm Trợ Giúp',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            letterSpacing: -0.2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (config != null &&
                ((config['support_email'] as String? ?? '').isNotEmpty ||
                    (config['hotline'] as String? ?? '').isNotEmpty))
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  '${config['support_email'] ?? ''} • ${config['hotline'] ?? ''}',
                ),
              ),
            // 1. Concierge Banner Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.brandBlack,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.camelGold.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.camelGold,
                            width: 0.8,
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.help_outline_rounded,
                              size: 12,
                              color: AppColors.softPeach,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'NÉORA · TRỢ GIÚP DEMO',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: AppColors.softPeach,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.support_agent_rounded,
                        color: Colors.white70,
                        size: 24,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Bạn cần hỗ trợ gì hôm nay?',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isRemote
                        ? 'Xem yêu cầu hỗ trợ, gửi tin nhắn và ảnh minh chứng cho NÉORA.'
                        : 'Khám phá câu hỏi thường gặp và thử trò chuyện với Stylist mẫu.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFD6CFC7),
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // 2. 4 Quick Topic Boxes
            const Text(
              'CHỦ ĐỀ HỖ TRỢ PHỔ BIẾN',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent:
                    112 + MediaQuery.textScalerOf(context).scale(40),
              ),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.cardBorder, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: cat['bg'] as Color,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(
                          child: Icon(
                            cat['icon'] as IconData,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        cat['title'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        cat['sub'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // 3. FAQ Accordion Section
            const Text(
              'CÂU HỎI THƯỜNG GẶP (FAQ)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.textMuted,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _faqs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final faq = _faqs[index];
                final isExpanded = _expandedIndex == index;

                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isExpanded
                          ? AppColors.camelGold
                          : AppColors.cardBorder,
                      width: isExpanded ? 1.4 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(18),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          onTap: () {
                            setState(() {
                              _expandedIndex = isExpanded ? null : index;
                            });
                          },
                          title: Text(
                            faq['q']!,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: isExpanded
                                  ? AppColors.brandBlack
                                  : AppColors.textPrimary,
                            ),
                          ),
                          trailing: AnimatedRotation(
                            turns: isExpanded ? 0.25 : 0.0,
                            duration: const Duration(milliseconds: 200),
                            child: const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 15,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (isExpanded)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Text(
                            isRemote
                                ? switch (index) {
                                    0 =>
                                      'Xem bảng size trong chi tiết sản phẩm. Nếu cần kiểm tra thêm, gửi ticket cho NÉORA kèm thông tin sản phẩm.',
                                    1 =>
                                      'Mở đơn đã giao và chọn đổi trả. Backend kiểm tra sản phẩm và thời hạn 30 ngày từ lần giao đã ghi nhận. Nhân viên xử lý yêu cầu và ảnh minh chứng.',
                                    2 =>
                                      'Theo dõi trạng thái và mã vận đơn trong chi tiết đơn. Thời gian dự kiến được cập nhật khi xử lý giao hàng.',
                                    3 =>
                                      'Điểm hội viên chưa có dịch vụ tích lũy thật. Các mã ưu đãi phù hợp được kiểm tra tại bước thanh toán.',
                                    _ =>
                                      'App hiện hỗ trợ COD. Biên nhận thu tiền xuất hiện khi nhân viên ghi nhận khoản thu; liên hệ NÉORA để xác nhận chính sách đồng kiểm.',
                                  }
                                : faq['a']!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 24),

            // 4. Demo chat entry
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.softPeach,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.cardBorder, width: 0.8),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.headset_mic_rounded,
                      color: AppColors.coralOrange,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tư vấn phối đồ mẫu',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Phản hồi tự động; chưa kết nối nhân viên thật',
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _openDemoChat,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.brandBlack,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      minimumSize: Size.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Mở chat',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionPanel(
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _openDemoChat,
            icon: const Text('💬', style: TextStyle(fontSize: 16)),
            label: Text(
              isRemote ? 'Liên hệ hỗ trợ NÉORA' : 'Thử chat với Stylist mẫu',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlack,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }
}
