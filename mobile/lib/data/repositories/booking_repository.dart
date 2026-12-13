import '../models/booking_model.dart';
import '../providers/cineflow_api_provider.dart';

class BookingRepository {
  final CineflowApiProvider api;

  BookingRepository(this.api);

  Future<SeatHoldModel> holdSeats(int showtimeId, List<int> seatIds) async {
    final res = await api.createSeatHold(showtimeId, seatIds);
    return SeatHoldModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<void> releaseHold(String holdUuid) => api.releaseSeatHold(holdUuid);

  Future<Map<String, dynamic>> validatePromo(String holdUuid, String promoCode) async {
    final res = await api.validatePromo(holdUuid, promoCode);
    return Map<String, dynamic>.from(res['data'] as Map);
  }

  Future<({BookingModel booking, PaymentModel payment})> createBooking({
    required String holdUuid,
    required String currency,
    required String idempotencyKey,
    String? promoCode,
  }) async {
    final res = await api.createBooking(
      holdUuid: holdUuid,
      currency: currency,
      idempotencyKey: idempotencyKey,
      promoCode: promoCode,
    );
    final data = Map<String, dynamic>.from(res['data'] as Map);
    return (
      booking: BookingModel.fromJson(Map<String, dynamic>.from(data['booking'] as Map)),
      payment: PaymentModel.fromJson(Map<String, dynamic>.from(data['payment'] as Map)),
    );
  }

  Future<List<BookingModel>> fetchBookings() async {
    final res = await api.getBookings();
    final list = (res['data'] as List?) ?? const [];
    return list
        .whereType<Map>()
        .map((e) => BookingModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<PaymentModel> checkPaymentStatus(String paymentUuid) async {
    final res = await api.getPaymentStatus(paymentUuid);
    return PaymentModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<PaymentModel> simulateSandboxPayment(
    String paymentUuid,
    String outcome,
  ) async {
    final res = await api.simulateSandboxPayment(paymentUuid, outcome);
    return PaymentModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }
}
