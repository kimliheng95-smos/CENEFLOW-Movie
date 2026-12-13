class BranchModel {
  final int id;
  final String code;
  final String name;
  final String city;
  final String address;
  final String? phone;
  final String timezone;

  const BranchModel({
    required this.id,
    required this.code,
    required this.name,
    required this.city,
    required this.address,
    this.phone,
    this.timezone = 'Asia/Phnom_Penh',
  });

  factory BranchModel.fromJson(Map<String, dynamic> json) => BranchModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        city: (json['city'] ?? 'Phnom Penh').toString(),
        address: (json['address'] ?? '').toString(),
        phone: json['phone']?.toString(),
        timezone: (json['timezone'] ?? 'Asia/Phnom_Penh').toString(),
      );
}
