import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../data/models/booking_model.dart';
import '../../routes/app_routes.dart';

class BookingConfirmationView extends StatelessWidget {
  const BookingConfirmationView({super.key});

  void _goHome() => Get.offAllNamed(AppRoutes.home);

  @override
  Widget build(BuildContext context) {
    final args = Map<String, dynamic>.from(Get.arguments as Map);
    final booking = args['booking'] as BookingModel;
    final payment = args['payment'] as PaymentModel;
    final locale = Get.isRegistered<LocaleService>()
        ? Get.find<LocaleService>()
        : LocaleService();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goHome();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            tooltip: locale.tr('Back to Home', 'ត្រឡប់ទៅទំព័រដើម'),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: _goHome,
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const CircleAvatar(
                  radius: 44,
                  backgroundColor: Color(0xFF064E3B),
                  child: Icon(Icons.check_circle_rounded, size: 54, color: CineflowTheme.stateSuccess),
                ),
                const SizedBox(height: 22),
                Text(
                  locale.tr('Booking Confirmed!', 'ការកក់ត្រូវបានបញ្ជាក់!'),
                  style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Order ${booking.bookingCode} · Ticket ${payment.ticketCode ?? 'Issued'}',
                  style: const TextStyle(color: CineflowTheme.textSecondary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          booking.movieTitle ?? 'Movie Ticket',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${booking.branchName ?? ''} · ${booking.theaterName ?? ''}',
                          style: const TextStyle(color: CineflowTheme.textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Seats: ${booking.seatCodes.join(', ')}',
                          style: const TextStyle(color: CineflowTheme.accentGold, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: () {
                    // Pop checkout steps back to Home and push My Tickets cleanly on top.
                    Get.offNamedUntil(
                      AppRoutes.tickets,
                      (route) => route.settings.name == AppRoutes.home,
                    );
                  },
                  icon: const Icon(Icons.qr_code_2),
                  label: Text(locale.tr('View My E-Ticket QR', 'មើលសំបុត្រ QR របស់ខ្ញុំ')),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _goHome,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18, color: CineflowTheme.textSecondary),
                  label: Text(
                    locale.tr('Back to Home', 'ត្រឡប់ទៅទំព័រដើម'),
                    style: const TextStyle(color: CineflowTheme.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
