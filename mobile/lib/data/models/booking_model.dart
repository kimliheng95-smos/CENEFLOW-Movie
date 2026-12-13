class HeldSeatItem {
  final int seatId;
  final String seatCode;
  final String seatType;
  final String priceUsd;

  const HeldSeatItem({
    required this.seatId,
    required this.seatCode,
    required this.seatType,
    required this.priceUsd,
  });

  factory HeldSeatItem.fromJson(Map<String, dynamic> json) => HeldSeatItem(
        seatId: (json['seat_id'] as num?)?.toInt() ?? 0,
        seatCode: (json['seat_code'] ?? '').toString(),
        seatType: (json['seat_type'] ?? 'STANDARD').toString(),
        priceUsd: (json['price_usd'] ?? '0.00').toString(),
      );
}

class SeatHoldModel {
  final String holdUuid;
  final int showtimeId;
  final List<HeldSeatItem> seats;
  final String subtotalUsd;
  final int subtotalKhr;
  final String expiresAtUtc;
  final int ttlSeconds;

  const SeatHoldModel({
    required this.holdUuid,
    required this.showtimeId,
    required this.seats,
    required this.subtotalUsd,
    required this.subtotalKhr,
    required this.expiresAtUtc,
    required this.ttlSeconds,
  });

  factory SeatHoldModel.fromJson(Map<String, dynamic> json) => SeatHoldModel(
        holdUuid: (json['hold_uuid'] ?? '').toString(),
        showtimeId: (json['showtime_id'] as num?)?.toInt() ?? 0,
        seats: (json['seats'] as List?)
                ?.whereType<Map>()
                .map((e) => HeldSeatItem.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        subtotalUsd: (json['subtotal_usd'] ?? '0.00').toString(),
        subtotalKhr: (json['subtotal_khr'] as num?)?.toInt() ?? 0,
        expiresAtUtc: (json['expires_at'] ?? '').toString(),
        ttlSeconds: (json['ttl_seconds'] as num?)?.toInt() ?? 300,
      );
}

class PaymentModel {
  final String paymentUuid;
  final String? bookingCode;
  final String provider;
  final String currency;
  final String amount;
  final String amountUsdEquivalent;
  final String? khqrPayload;
  final String? khqrMd5;
  final String status;
  final String? expiresAtUtc;
  final String? paidAtUtc;
  final String? ticketCode;

  const PaymentModel({
    required this.paymentUuid,
    this.bookingCode,
    required this.provider,
    required this.currency,
    required this.amount,
    required this.amountUsdEquivalent,
    this.khqrPayload,
    this.khqrMd5,
    required this.status,
    this.expiresAtUtc,
    this.paidAtUtc,
    this.ticketCode,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) => PaymentModel(
        paymentUuid: (json['payment_uuid'] ?? '').toString(),
        bookingCode: json['booking_code']?.toString(),
        provider: (json['provider'] ?? 'SANDBOX').toString(),
        currency: (json['currency'] ?? 'USD').toString(),
        amount: (json['amount'] ?? '0').toString(),
        amountUsdEquivalent: (json['amount_usd_equivalent'] ?? '0.00').toString(),
        khqrPayload: json['khqr_payload']?.toString(),
        khqrMd5: json['khqr_md5']?.toString(),
        status: (json['status'] ?? 'PENDING').toString(),
        expiresAtUtc: json['expires_at']?.toString(),
        paidAtUtc: json['paid_at']?.toString(),
        ticketCode: json['ticket_code']?.toString(),
      );
}

class BookingModel {
  final String bookingCode;
  final String status;
  final int seatCount;
  final String subtotalUsd;
  final String discountUsd;
  final String totalUsd;
  final int totalKhrEstimate;
  final List<String> seatCodes;
  final String? movieTitle;
  final String? branchName;
  final String? theaterName;
  final String? startsAtUtc;
  final PaymentModel? payment;
  final String? ticketCode;
  final String? expiresAtUtc;

  const BookingModel({
    required this.bookingCode,
    required this.status,
    required this.seatCount,
    required this.subtotalUsd,
    required this.discountUsd,
    required this.totalUsd,
    required this.totalKhrEstimate,
    required this.seatCodes,
    this.movieTitle,
    this.branchName,
    this.theaterName,
    this.startsAtUtc,
    this.payment,
    this.ticketCode,
    this.expiresAtUtc,
  });

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    final pricing = Map<String, dynamic>.from(json['pricing'] as Map? ?? {});
    final showtime = json['showtime'] as Map?;
    final seats = (json['seats'] as List?) ?? const [];
    final pay = json['payment'] as Map?;

    return BookingModel(
      bookingCode: (json['booking_code'] ?? '').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      seatCount: (json['seat_count'] as num?)?.toInt() ?? 0,
      subtotalUsd: (pricing['subtotal_usd'] ?? '0.00').toString(),
      discountUsd: (pricing['discount_usd'] ?? '0.00').toString(),
      totalUsd: (pricing['total_usd'] ?? '0.00').toString(),
      totalKhrEstimate: (pricing['total_khr_estimate'] as num?)?.toInt() ?? 0,
      seatCodes: seats
          .whereType<Map>()
          .map((s) => (s['seat_code'] ?? '').toString())
          .toList(),
      movieTitle: showtime?['movie_title']?.toString(),
      branchName: showtime?['branch_name']?.toString(),
      theaterName: showtime?['theater_name']?.toString(),
      startsAtUtc: showtime?['starts_at_utc']?.toString(),
      payment: pay != null ? PaymentModel.fromJson(Map<String, dynamic>.from(pay)) : null,
      ticketCode: json['ticket_code']?.toString(),
      expiresAtUtc: json['expires_at']?.toString(),
    );
  }
}
