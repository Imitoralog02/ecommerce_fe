import '../../../../core/widgets/bottom_action_panel.dart';
import '../../../../core/media/di/media_picker_providers.dart';
import '../../../../core/media/domain/media_picker_repository.dart';
import '../../../../core/media/presentation/media_source_sheet.dart';
import '../../../../core/media/presentation/media_reference_image.dart';
import '../../../../core/network/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/product_visual_widget.dart';
import '../../../cart/domain/entities/cart_item_entity.dart';
import '../../../orders/domain/entities/order_entity.dart';
import '../../../settings/presentation/viewmodels/settings_viewmodel.dart';
import '../../../wallet/presentation/viewmodels/wallet_viewmodel.dart';
import '../../domain/entities/review_entity.dart';
import '../viewmodels/review_viewmodel.dart';
import '../../di/review_providers.dart';

class WriteReviewScreen extends ConsumerStatefulWidget {
  final OrderEntity? order;
  final CartItemEntity item;

  const WriteReviewScreen({super.key, this.order, required this.item});

  @override
  ConsumerState<WriteReviewScreen> createState() => _WriteReviewScreenState();
}

class _WriteReviewScreenState extends ConsumerState<WriteReviewScreen> {
  int _rating = 5;
  String _selectedFit = 'Vừa vặn hoàn hảo';
  final TextEditingController _heightController = TextEditingController(
    text: '162',
  );
  final TextEditingController _weightController = TextEditingController(
    text: '48',
  );
  final TextEditingController _reviewController = TextEditingController();

  final List<String> _fitOptions = ['Hơi chật', 'Vừa vặn hoàn hảo', 'Hơi rộng'];

  final List<String> _quickTags = [
    'Chất vải mềm mại ✨',
    'Đường may sắc sảo 🧵',
    'Chuẩn phom tôn dáng 👗',
    'Màu đẹp hơn ảnh 📸',
    'Đóng gói cẩn thận 📦',
    'Đóng gói NÉORA sang trọng 🎁',
  ];

  final List<String> _uploadedPhotos = [];
  bool _pickingPhoto = false;
  bool _submitting = false, _publishPhotos = false, _shareMeasurements = false;
  bool get _remote => ref.read(reviewApiRepositoryProvider) != null;

  String get _ratingLabel {
    switch (_rating) {
      case 1:
        return 'Rất không hài lòng 😞';
      case 2:
        return 'Chưa ưng ý 🙁';
      case 3:
        return 'Bình thường 😐';
      case 4:
        return 'Hài lòng, đúng mô tả 😊';
      case 5:
      default:
        return 'Tuyệt vời, vượt mong đợi! ✨';
    }
  }

  void _addQuickTag(String tag) {
    setState(() {
      if (_reviewController.text.isEmpty) {
        _reviewController.text = tag;
      } else {
        _reviewController.text = '${_reviewController.text}, $tag';
      }
    });
  }

  Future<void> _submitReview() async {
    if (_pickingPhoto || _submitting) return;
    final height = int.tryParse(_heightController.text.trim());
    final weight = int.tryParse(_weightController.text.trim());
    final comment = _reviewController.text.trim();
    if ((!_remote || _shareMeasurements) &&
        (height == null || height < 80 || height > 250)) {
      _showValidationMessage('Vui lòng nhập chiều cao hợp lệ từ 80–250 cm.');
      return;
    }
    if ((!_remote || _shareMeasurements) &&
        (weight == null || weight < 20 || weight > 300)) {
      _showValidationMessage('Vui lòng nhập cân nặng hợp lệ từ 20–300 kg.');
      return;
    }
    if (comment.runes.length < 10) {
      _showValidationMessage('Hãy chia sẻ cảm nhận ít nhất 10 ký tự.');
      return;
    }
    if (comment.length > 2000) {
      _showValidationMessage('Đánh giá tối đa 2.000 ký tự.');
      return;
    }
    if (_remote) {
      if (widget.order == null ||
          widget.order!.status != OrderStatus.delivered) {
        _showValidationMessage('Hãy mở đánh giá từ đơn hàng đã giao.');
        return;
      }
      if (_uploadedPhotos.isNotEmpty && !_publishPhotos) {
        _showValidationMessage(
          'Cần đồng ý công khai ảnh cùng đánh giá, hoặc bỏ ảnh trước khi gửi.',
        );
        return;
      }
      FocusScope.of(context).unfocus();
      setState(() => _submitting = true);
      try {
        await ref
            .read(reviewViewModelProvider(widget.item.product.id).notifier)
            .submitRemote(
              ReviewSubmission(
                productId: widget.item.product.id,
                orderId: widget.order!.id,
                size: widget.item.selectedSize,
                color: widget.item.selectedColor,
                rating: _rating,
                comment: comment,
                fit: switch (_selectedFit) {
                  'Hơi chật' => 'SMALL',
                  'Hơi rộng' => 'LARGE',
                  _ => 'TRUE_TO_SIZE',
                },
                heightCm: _shareMeasurements ? height : null,
                weightKg: _shareMeasurements ? weight : null,
                images: List.of(_uploadedPhotos),
                publishImages: _publishPhotos,
              ),
            );
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dialog) => AlertDialog(
            title: const Text('Đã gửi đánh giá'),
            content: const Text(
              'Đánh giá của bạn đã được lưu. Bạn có thể xem và xóa tại phần đánh giá của sản phẩm.',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialog);
                  Navigator.pop(context, true);
                },
                child: const Text('Hoàn tất'),
              ),
            ],
          ),
        );
      } catch (error) {
        if (mounted) {
          _showValidationMessage(
            error is ApiException
                ? error.message
                : 'Không gửi được đánh giá. Hãy thử lại.',
          );
        }
      } finally {
        if (mounted) setState(() => _submitting = false);
      }
      return;
    }

    final reviewId = 'review_${DateTime.now().millisecondsSinceEpoch}';
    final profile = ref.read(settingsViewModelProvider).profile;
    final review = ReviewEntity(
      id: reviewId,
      userName: profile.name,
      userAvatar: 'assets/images/real/onb_shopping.jpg',
      rating: _rating.toDouble(),
      date: 'Vừa xong',
      purchasedSize: 'Size ${widget.item.selectedSize}',
      purchasedColor: widget.item.selectedColor,
      buyerHeight: '${height}cm',
      buyerWeight: '${weight}kg',
      fitFeedback: _selectedFit,
      comment: comment,
      reviewImages: List.unmodifiable(_uploadedPhotos),
    );
    final added = ref
        .read(reviewViewModelProvider(widget.item.product.id).notifier)
        .submitReview(
          review: review,
          submissionKey:
              '${widget.order?.id ?? 'standalone'}:${widget.item.product.id}',
        );
    if (!added) {
      _showValidationMessage('Sản phẩm trong đơn hàng này đã được đánh giá.');
      return;
    }
    ref.read(walletViewModelProvider.notifier).addReviewReward(reviewId);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.softPeach,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('🪙', style: TextStyle(fontSize: 36)),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '+50 XU NÉORA',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: AppColors.coralOrange,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cảm ơn bạn đã gửi đánh giá chi tiết!\nXu thưởng đã được cộng trực tiếp vào Ví NÉORA Club của bạn.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx); // Close dialog
                    Navigator.pop(context, true); // Pop screen with success
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.brandBlack,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'TUYỆT VỜI',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showValidationMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.brandBlack,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _pickReviewImage() async {
    if (_uploadedPhotos.length >= 5 || _pickingPhoto || _submitting) return;
    final simulated = ref.read(mediaPickerRepositoryProvider).isSimulated;
    final source = simulated
        ? MediaPickerSource.gallery
        : await showMediaSourceSheet(context);
    if (!mounted || source == null) return;
    setState(() => _pickingPhoto = true);
    try {
      final path = await ref
          .read(reviewViewModelProvider(widget.item.product.id).notifier)
          .pickReviewImage(source: source);
      if (mounted && path != null) {
        setState(() {
          _uploadedPhotos.add(path);
          _publishPhotos = false;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException
                  ? error.message
                  : 'Không tải được ảnh. Vui lòng thử lại.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pickingPhoto = false);
    }
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: true,
        title: const Text(
          'Đánh Giá Sản Phẩm',
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      bottomNavigationBar: BottomActionPanel(
        child: SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _pickingPhoto || _submitting ? null : _submitReview,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.brandBlack,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: _remote
                ? Text(
                    _submitting ? 'Đang gửi đánh giá…' : 'GỬI ĐÁNH GIÁ',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('🪙', style: TextStyle(fontSize: 16)),
                      SizedBox(width: 8),
                      Text(
                        'GỬI ĐÁNH GIÁ (+50 XU)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
      body: AbsorbPointer(
        absorbing: _submitting,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Reward Callout Banner
              if (_remote)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Nhận xét của bạn sẽ hiển thị công khai. Chỉ đơn đã giao mới được đánh giá.',
                  ),
                ),
              if (!_remote)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softPeach,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.coralOrange.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Text('✨', style: TextStyle(fontSize: 22)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tặng 50 Xu NÉORA Club',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: AppColors.coralOrange,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Phần gửi đánh giá và tích xu hiện là demo. Bạn có thể đính kèm tối đa 5 ảnh.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 16),

              // 2. Product Summary Card
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 60,
                        height: 60,
                        child: ProductVisualWidget(
                          imageType: widget.item.product.imageType,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.item.product.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Phân loại: ${widget.item.selectedColor} / Size ${widget.item.selectedSize}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 3. Interactive Star Rating
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Chất lượng sản phẩm thế nào?',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final starValue = index + 1;
                          return GestureDetector(
                            onTap: () => setState(() => _rating = starValue),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              child: Icon(
                                starValue <= _rating
                                    ? Icons.star_rounded
                                    : Icons.star_outline_rounded,
                                size: (constraints.maxWidth / 5 - 12).clamp(
                                  20,
                                  38,
                                ),
                                color: const Color(0xFFC8A97E),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _ratingLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.coralOrange,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 4. Fit Assessment
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Text('👗', style: TextStyle(fontSize: 15)),
                        SizedBox(width: 8),
                        Text(
                          'Độ vừa vặn thực tế',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: _fitOptions.map((fit) {
                        final isSelected = _selectedFit == fit;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedFit = fit),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.brandBlack
                                    : const Color(0xFFF7F4EF),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.brandBlack
                                      : AppColors.cardBorder,
                                ),
                              ),
                              child: Text(
                                fit,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 16),
                    const Divider(height: 1, color: Color(0xFFF0EBE3)),
                    const SizedBox(height: 14),

                    // Buyer Measurements (Height / Weight)
                    const Text(
                      'Số đo của bạn (giúp người mua sau tham khảo size):',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                'Cao: ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7F4EF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: TextField(
                                    controller: _heightController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    decoration: const InputDecoration(
                                      suffixText: 'cm ',
                                      suffixStyle: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                'Nặng: ',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              Expanded(
                                child: Container(
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF7F4EF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: TextField(
                                    controller: _weightController,
                                    keyboardType: TextInputType.number,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    decoration: const InputDecoration(
                                      suffixText: 'kg ',
                                      suffixStyle: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                      border: InputBorder.none,
                                      contentPadding: EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 5. Review Text with Quick Tag Prompts
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Chia sẻ cảm nhận chi tiết',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _reviewController,
                      maxLines: 4,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.brandBlack,
                      ),
                      decoration: InputDecoration(
                        hintText:
                            'Chất vải có mềm mại không? Phom đầm lên dáng ra sao? Đường may và bao bì đóng gói thế nào?...',
                        hintStyle: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF7F4EF),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.all(14),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Gợi ý nhanh:',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _quickTags.map((tag) {
                        return GestureDetector(
                          onTap: () => _addQuickTag(tag),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F4EF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.cardBorder),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 6. Photo Attachments
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('📸', style: TextStyle(fontSize: 15)),
                            SizedBox(width: 8),
                            Text(
                              'Ảnh đính kèm',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_uploadedPhotos.length}/5 ảnh',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 84,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          ..._uploadedPhotos.map((photoPath) {
                            return Container(
                              width: 84,
                              height: 84,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(13),
                                    child: MediaReferenceImage(
                                      photoPath,
                                      width: 84,
                                      height: 84,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  Positioned(
                                    top: 4,
                                    right: 4,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _uploadedPhotos.remove(photoPath);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          // Add Button
                          GestureDetector(
                            onTap: _pickingPhoto || _submitting
                                ? null
                                : _pickReviewImage,
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF7F4EF),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.cardBorder,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.add_a_photo_outlined,
                                    size: 24,
                                    color: AppColors.textSecondary,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Thêm ảnh',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              if (_remote) ...[
                CheckboxListTile(
                  value: _shareMeasurements,
                  onChanged: _submitting
                      ? null
                      : (value) =>
                            setState(() => _shareMeasurements = value ?? false),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Chia sẻ số đo cùng đánh giá'),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
                if (_uploadedPhotos.isNotEmpty)
                  CheckboxListTile(
                    value: _publishPhotos,
                    onChanged: _submitting
                        ? null
                        : (value) =>
                              setState(() => _publishPhotos = value ?? false),
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Tôi đồng ý công khai những ảnh này cùng đánh giá',
                    ),
                    subtitle: const Text(
                      'Ảnh được sao chép để xuất bản. Muốn gỡ ảnh công khai, hãy xóa đánh giá.',
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
