import 'package:get/get.dart';
import '../core/middleware/auth_middleware.dart';
import '../modules/auth/login_view.dart';
import '../modules/auth/register_view.dart';
import '../modules/bookings/booking_summary_view.dart';
import '../modules/checkout/booking_confirmation_view.dart';
import '../modules/checkout/checkout_khqr_view.dart';
import '../modules/cinemas/branch_selection_view.dart';
import '../modules/home/home_view.dart';
import '../modules/movies/movie_details_view.dart';
import '../modules/notifications/notifications_view.dart';
import '../modules/profile/profile_view.dart';
import '../modules/seats/seat_map_view.dart';
import '../modules/showtimes/showtime_selection_view.dart';
import '../modules/splash/splash_view.dart';
import '../modules/tickets/ticket_qr_detail_view.dart';
import '../modules/tickets/tickets_view.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final routes = <GetPage<dynamic>>[
    GetPage(name: AppRoutes.splash, page: () => const SplashView()),
    GetPage(name: AppRoutes.login, page: () => const LoginView()),
    GetPage(name: AppRoutes.register, page: () => const RegisterView()),
    GetPage(name: AppRoutes.home, page: () => const HomeView()),
    GetPage(name: AppRoutes.movieDetails, page: () => const MovieDetailsView()),
    GetPage(name: AppRoutes.branchSelection, page: () => const BranchSelectionView()),
    GetPage(name: AppRoutes.showtimes, page: () => const ShowtimeSelectionView()),
    GetPage(name: AppRoutes.seatMap, page: () => const SeatMapView()),
    GetPage(
      name: AppRoutes.bookingSummary,
      page: () => const BookingSummaryView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.checkoutKhqr,
      page: () => const CheckoutKhqrView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.bookingConfirmed,
      page: () => const BookingConfirmationView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.tickets,
      page: () => const TicketsView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.ticketDetail,
      page: () => const TicketQrDetailView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      middlewares: [AuthMiddleware()],
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsView(),
      middlewares: [AuthMiddleware()],
    ),
  ];
}
