import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/network/api_client.dart';
import 'core/network/connectivity_service.dart';
import 'core/services/locale_service.dart';
import 'core/storage/secure_storage_service.dart';
import 'core/storage/ticket_cache_service.dart';
import 'core/theme/cineflow_theme.dart';
import 'data/providers/cineflow_api_provider.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/booking_repository.dart';
import 'data/repositories/cinema_repository.dart';
import 'data/repositories/ticket_repository.dart';
import 'modules/auth/auth_controller.dart';
import 'modules/home/home_controller.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initCineflowDependencies();
  runApp(const CineflowApp());
}
Future<void> initCineflowDependencies() async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Graceful local fallback when Firebase native configs are not yet attached.
  }
  final storage = SecureStorageService();
  final cache = TicketCacheService();
  Get.put(LocaleService(), permanent: true);
  await Get.putAsync(() => ConnectivityService().init(), permanent: true);

  late final AuthController authController;
  final apiClient = ApiClient(
    storage: storage,
    onSessionExpired: () => authController.handleSessionExpired(),
  );
  final provider = CineflowApiProvider(apiClient);

  final authRepo = AuthRepository(api: provider, storage: storage);
  final cinemaRepo = CinemaRepository(api: provider, cache: cache);
  final bookingRepo = BookingRepository(provider);
  final ticketRepo = TicketRepository(api: provider, cache: cache);

  Get.put(apiClient, permanent: true);
  Get.put(provider, permanent: true);
  Get.put(authRepo, permanent: true);
  Get.put(cinemaRepo, permanent: true);
  Get.put(bookingRepo, permanent: true);
  Get.put(ticketRepo, permanent: true);

  authController = Get.put(AuthController(authRepo), permanent: true);
  Get.lazyPut(() => HomeController(cinemaRepo), fenix: true);
}
class CineflowApp extends StatelessWidget {
  const CineflowApp({super.key});
  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'CINEFLOW',
      debugShowCheckedModeBanner: false,
      theme: CineflowTheme.darkTheme,
      initialRoute: AppRoutes.splash,
      getPages: AppPages.routes,
    );
  }
}