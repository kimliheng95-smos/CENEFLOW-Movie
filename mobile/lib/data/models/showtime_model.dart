class ShowtimeModel {
  final int id;
  final int movieId;
  final int theaterId;
  final int cinemaBranchId;
  final String startsAtUtc;
  final String? startsAtLocal;
  final String basePriceUsd;
  final String status;
  final int availableSeatsCount;
  final String? theaterName;
  final String? screenType;
  final String? branchName;
  final String? movieTitle;

  const ShowtimeModel({
    required this.id,
    required this.movieId,
    required this.theaterId,
    required this.cinemaBranchId,
    required this.startsAtUtc,
    this.startsAtLocal,
    required this.basePriceUsd,
    required this.status,
    this.availableSeatsCount = 0,
    this.theaterName,
    this.screenType,
    this.branchName,
    this.movieTitle,
  });

  factory ShowtimeModel.fromJson(Map<String, dynamic> json) {
    final theater = json['theater'] as Map?;
    final branch = json['branch'] as Map?;
    final movie = json['movie'] as Map?;
    return ShowtimeModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      movieId: (json['movie_id'] as num?)?.toInt() ?? 0,
      theaterId: (json['theater_id'] as num?)?.toInt() ?? 0,
      cinemaBranchId: (json['cinema_branch_id'] as num?)?.toInt() ?? 0,
      startsAtUtc: (json['starts_at_utc'] ?? '').toString(),
      startsAtLocal: json['starts_at_local']?.toString(),
      basePriceUsd: (json['base_price_usd'] ?? '0.00').toString(),
      status: (json['status'] ?? 'ON_SALE').toString(),
      availableSeatsCount: (json['available_seats_count'] as num?)?.toInt() ?? 0,
      theaterName: theater?['name']?.toString(),
      screenType: theater?['screen_type']?.toString(),
      branchName: branch?['name']?.toString(),
      movieTitle: movie?['title']?.toString(),
    );
  }
}
