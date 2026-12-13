class PromotionModel {
  final int id;
  final String code;
  final String name;
  final String? description;
  final String discountType;
  final double discountValue;
  final double minOrderUsd;
  final String? endsAtUtc;

  const PromotionModel({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.discountType,
    required this.discountValue,
    required this.minOrderUsd,
    this.endsAtUtc,
  });

  factory PromotionModel.fromJson(Map<String, dynamic> json) => PromotionModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        description: json['description']?.toString(),
        discountType: (json['discount_type'] ?? 'PERCENTAGE').toString(),
        discountValue: double.tryParse((json['discount_value'] ?? '0').toString()) ?? 0,
        minOrderUsd: double.tryParse((json['min_order_usd'] ?? '0').toString()) ?? 0,
        endsAtUtc: json['ends_at']?.toString(),
      );
}
