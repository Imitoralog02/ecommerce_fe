class PromotionOffer {
  const PromotionOffer({
    required this.code,
    required this.title,
    required this.type,
    required this.value,
    required this.minSubtotal,
    required this.available,
    required this.remainingUses,
    this.endsAt,
    this.previewDiscount = 0,
    this.benefitLabel,
    this.conditions,
  });

  final String code;
  final String title;
  final String type;
  final double value;
  final double minSubtotal;
  final bool available;
  final int? remainingUses;
  final DateTime? endsAt;
  final double previewDiscount;
  final String? benefitLabel;
  final String? conditions;

  PromotionOffer withPreview(double discount) => PromotionOffer(
    code: code,
    title: title,
    type: type,
    value: value,
    minSubtotal: minSubtotal,
    available: available,
    remainingUses: remainingUses,
    endsAt: endsAt,
    previewDiscount: discount,
    benefitLabel: benefitLabel,
    conditions: conditions,
  );
}
