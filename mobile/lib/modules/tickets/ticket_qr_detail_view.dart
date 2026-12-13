import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/date_time_formatter.dart';
import '../../data/models/ticket_model.dart';
import '../../routes/app_routes.dart';

class TicketQrDetailView extends StatelessWidget {
  const TicketQrDetailView({super.key});

  void _goBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Get.back();
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticket = Get.arguments as TicketModel;
    final locale = Get.isRegistered<LocaleService>()
        ? Get.find<LocaleService>()
        : LocaleService();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goBack(context);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: locale.tr('Back', 'ត្រឡប់ក្រោយ'),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => _goBack(context),
          ),
          title: Text(ticket.ticketCode),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Text(
                    ticket.movieTitle ?? 'CINEFLOW E-Ticket',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${ticket.branchName ?? ''} · ${ticket.theaterName ?? ''} (${ticket.screenType ?? '2D'})',
                    style: const TextStyle(color: CineflowTheme.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateTimeFormatter.formatShowtime(ticket.startsAtUtc),
                    style: const TextStyle(color: CineflowTheme.accentGold, fontWeight: FontWeight.w700),
                  ),
                  const Divider(height: 28),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: QrImageView(
                      data: ticket.qrPayload ?? ticket.ticketCode,
                      size: 220,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'SEATS: ${ticket.seats}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    label: Text('STATUS: ${ticket.status}'),
                    backgroundColor: ticket.status == 'ACTIVE'
                        ? const Color(0xFF064E3B)
                        : CineflowTheme.bgElevated,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Booking: ${ticket.bookingCode ?? '-'} · Ticket: ${ticket.ticketCode}',
                    style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 14),
            child: OutlinedButton.icon(
              onPressed: () => _goBack(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                side: const BorderSide(color: CineflowTheme.borderGlass),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text(locale.tr('Back to Tickets', 'ត្រឡប់ក្រោយ')),
            ),
          ),
        ),
      ),
    );
  }
}
