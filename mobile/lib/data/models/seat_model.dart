class SeatModel {
  final int id;
  final int seatId;
  final String seatCode;
  final String rowLabel;
  final int seatNumber;
  final int rowIndex;
  final int colIndex;
  final String seatType;
  final double priceUsd;
  final int priceKhr;
  final String status;
  final bool heldByMe;

  const SeatModel({
    required this.id,
    required this.seatId,
    required this.seatCode,
    required this.rowLabel,
    required this.seatNumber,
    required this.rowIndex,
    required this.colIndex,
    required this.seatType,
    required this.priceUsd,
    required this.priceKhr,
    required this.status,
    this.heldByMe = false,
  });

  bool get isSelectable => status == 'AVAILABLE' || heldByMe;

  factory SeatModel.fromJson(Map<String, dynamic> json) => SeatModel(
        id: (json['id'] as num?)?.toInt() ?? 0,
        seatId: (json['seat_id'] as num?)?.toInt() ?? 0,
        seatCode: (json['seat_code'] ?? '').toString(),
        rowLabel: (json['row_label'] ?? '').toString(),
        seatNumber: (json['seat_number'] as num?)?.toInt() ?? 0,
        rowIndex: (json['row_index'] as num?)?.toInt() ?? 0,
        colIndex: (json['col_index'] as num?)?.toInt() ?? 0,
        seatType: (json['seat_type'] ?? 'STANDARD').toString(),
        priceUsd: double.tryParse((json['price_usd'] ?? '0').toString()) ?? 0,
        priceKhr: (json['price_khr'] as num?)?.toInt() ?? 0,
        status: (json['status'] ?? 'AVAILABLE').toString(),
        heldByMe: json['held_by_me'] == true,
      );
}

class SeatMapData {
  final int showtimeId;
  final String movieTitle;
  final String branchName;
  final String startsAtUtc;
  final String theaterName;
  final String screenType;
  final int totalRows;
  final int totalCols;
  final double usdToKhrRate;
  final List<SeatModel> seats;

  const SeatMapData({
    required this.showtimeId,
    required this.movieTitle,
    required this.branchName,
    required this.startsAtUtc,
    required this.theaterName,
    required this.screenType,
    required this.totalRows,
    required this.totalCols,
    required this.usdToKhrRate,
    required this.seats,
  });

  factory SeatMapData.fromJson(Map<String, dynamic> json) {
    final st = Map<String, dynamic>.from(json['showtime'] as Map? ?? {});
    final th = Map<String, dynamic>.from(json['theater'] as Map? ?? {});
    final cur = Map<String, dynamic>.from(json['currency'] as Map? ?? {});
    final rawSeats = (json['seats'] as List?) ?? const [];

    return SeatMapData(
      showtimeId: (st['id'] as num?)?.toInt() ?? 0,
      movieTitle: (st['movie_title'] ?? '').toString(),
      branchName: (st['branch_name'] ?? '').toString(),
      startsAtUtc: (st['starts_at_utc'] ?? '').toString(),
      theaterName: (th['name'] ?? '').toString(),
      screenType: (th['screen_type'] ?? '2D').toString(),
      totalRows: (th['total_rows'] as num?)?.toInt() ?? 0,
      totalCols: (th['total_cols'] as num?)?.toInt() ?? 0,
      usdToKhrRate: (cur['usd_to_khr_rate'] as num?)?.toDouble() ?? 4100,
      seats: rawSeats
          .whereType<Map>()
          .map((e) => SeatModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}
