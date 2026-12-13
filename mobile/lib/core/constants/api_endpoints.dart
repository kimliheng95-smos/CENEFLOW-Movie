class ApiEndpoints {
  ApiEndpoints._();

  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';

  static const String profile = '/users/profile';
  static const String password = '/users/password';
  static const String devices = '/users/devices';
  static const String notifications = '/notifications';
  static String notificationRead(int id) => '/notifications/$id/read';

  static const String cinemas = '/cinemas';
  static const String branches = '/branches';
  static const String promotions = '/promotions';
  static const String genres = '/genres';
  static const String movies = '/movies';
  static String movieDetail(String slug) => '/movies/$slug';

  static const String showtimes = '/showtimes';
  static String showtimeSeats(int showtimeId) => '/showtimes/$showtimeId/seats';

  static const String holds = '/bookings/holds';
  static String releaseHold(String holdUuid) => '/bookings/holds/$holdUuid';
  static const String validatePromo = '/bookings/validate-promo';
  static const String bookings = '/bookings';
  static String bookingDetail(String code) => '/bookings/$code';
  static String cancelBooking(String code) => '/bookings/$code/cancel';

  static String paymentStatus(String paymentUuid) => '/payments/$paymentUuid/status';
  static String paymentSandboxSimulate(String paymentUuid) =>
      '/payments/$paymentUuid/sandbox-simulate';

  static const String tickets = '/tickets';
  static String ticketDetail(String code) => '/tickets/$code';
}
