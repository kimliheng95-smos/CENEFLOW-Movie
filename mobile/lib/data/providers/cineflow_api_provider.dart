import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';

class CineflowApiProvider {
  final ApiClient client;

  CineflowApiProvider(this.client);

  Future<Map<String, dynamic>> register(Map<String, dynamic> payload) async =>
      Map<String, dynamic>.from(await client.post(ApiEndpoints.register, data: payload));

  Future<Map<String, dynamic>> login(Map<String, dynamic> payload) async =>
      Map<String, dynamic>.from(await client.post(ApiEndpoints.login, data: payload));

  Future<void> logout() => client.post(ApiEndpoints.logout);

  Future<Map<String, dynamic>> me() async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.me));

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> payload) async =>
      Map<String, dynamic>.from(await client.patch(ApiEndpoints.profile, data: payload));

  Future<void> registerDevice(Map<String, dynamic> payload) =>
      client.post(ApiEndpoints.devices, data: payload);

  Future<Map<String, dynamic>> getNotifications() async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.notifications));

  Future<void> markNotificationRead(int id) =>
      client.patch(ApiEndpoints.notificationRead(id));

  Future<Map<String, dynamic>> getGenres() async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.genres));

  Future<Map<String, dynamic>> getPromotions() async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.promotions));

  Future<Map<String, dynamic>> getMovies({
    String? status,
    String? genre,
    int? branchId,
    String? search,
    int perPage = 50,
  }) async =>
      Map<String, dynamic>.from(
        await client.get(
          ApiEndpoints.movies,
          query: {
            'status': ?status,
            'genre': ?genre,
            'branch_id': ?branchId,
            if (search != null && search.isNotEmpty) 'search': search,
            'per_page': perPage,
          },
        ),
      );

  Future<Map<String, dynamic>> getMovieDetail(String slug) async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.movieDetail(slug)));

  Future<Map<String, dynamic>> getBranches({int? movieId}) async =>
      Map<String, dynamic>.from(
        await client.get(
          ApiEndpoints.branches,
          query: {'movie_id': ?movieId},
        ),
      );

  Future<Map<String, dynamic>> getShowtimes({
    int? movieId,
    int? branchId,
    String? date,
    int perPage = 50,
  }) async =>
      Map<String, dynamic>.from(
        await client.get(
          ApiEndpoints.showtimes,
          query: {
            'movie_id': ?movieId,
            'branch_id': ?branchId,
            'date': ?date,
            'per_page': perPage,
          },
        ),
      );

  Future<Map<String, dynamic>> getShowtimeSeats(int showtimeId) async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.showtimeSeats(showtimeId)));

  Future<Map<String, dynamic>> createSeatHold(int showtimeId, List<int> seatIds) async =>
      Map<String, dynamic>.from(
        await client.post(ApiEndpoints.holds, data: {
          'showtime_id': showtimeId,
          'seat_ids': seatIds,
        }),
      );

  Future<void> releaseSeatHold(String holdUuid) =>
      client.delete(ApiEndpoints.releaseHold(holdUuid));

  Future<Map<String, dynamic>> validatePromo(String holdUuid, String promoCode) async =>
      Map<String, dynamic>.from(
        await client.post(ApiEndpoints.validatePromo, data: {
          'hold_uuid': holdUuid,
          'promo_code': promoCode,
        }),
      );

  Future<Map<String, dynamic>> createBooking({
    required String holdUuid,
    required String currency,
    required String idempotencyKey,
    String? promoCode,
  }) async =>
      Map<String, dynamic>.from(
        await client.post(
          ApiEndpoints.bookings,
          data: {
            'hold_uuid': holdUuid,
            'currency': currency,
            if (promoCode != null && promoCode.isNotEmpty) 'promo_code': promoCode,
          },
          headers: {'Idempotency-Key': idempotencyKey},
        ),
      );

  Future<Map<String, dynamic>> getBookings() async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.bookings));

  Future<Map<String, dynamic>> getPaymentStatus(String paymentUuid) async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.paymentStatus(paymentUuid)));

  Future<Map<String, dynamic>> simulateSandboxPayment(
    String paymentUuid,
    String outcome,
  ) async =>
      Map<String, dynamic>.from(
        await client.post(
          ApiEndpoints.paymentSandboxSimulate(paymentUuid),
          data: {'outcome': outcome},
        ),
      );

  Future<Map<String, dynamic>> getTickets() async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.tickets));

  Future<Map<String, dynamic>> getTicketDetail(String ticketCode) async =>
      Map<String, dynamic>.from(await client.get(ApiEndpoints.ticketDetail(ticketCode)));
}
