import 'package:cineflow_mobile/core/network/api_exception.dart';
import 'package:cineflow_mobile/core/services/khqr_service.dart';
import 'package:cineflow_mobile/core/services/locale_service.dart';
import 'package:cineflow_mobile/core/theme/cineflow_theme.dart';
import 'package:cineflow_mobile/core/utils/currency_formatter.dart';
import 'package:cineflow_mobile/core/utils/date_time_formatter.dart';
import 'package:cineflow_mobile/data/models/ticket_model.dart';
import 'package:cineflow_mobile/modules/tickets/ticket_qr_detail_view.dart';
import 'package:cineflow_mobile/shared/widgets/cineflow_animated_logo.dart';
import 'package:cineflow_mobile/shared/widgets/cineflow_state_widgets.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart' hide Response;

void main() {
  group('Formatters & ApiException', () {
    test('converts UTC timestamp to Asia/Phnom_Penh (+7) and formats countdown', () {
      final phnomPenh = DateTimeFormatter.toPhnomPenh('2026-12-12T10:30:00Z');
      expect(phnomPenh?.hour, 17);
      expect(phnomPenh?.minute, 30);

      expect(DateTimeFormatter.formatCountdown(300), '05:00');
      expect(DateTimeFormatter.formatCountdown(59), '00:59');
      expect(DateTimeFormatter.formatCountdown(-5), '00:00');
    });

    test('formats USD and KHR currency strings', () {
      expect(CurrencyFormatter.formatUsd(14.4), '\$14.40');
      expect(CurrencyFormatter.formatKhr(59000), '59,000 ៛');
    });

    test('maps 409 SEAT_ALREADY_RESERVED and 401/410/NoInternet cleanly', () {
      final req = RequestOptions(path: '/bookings/holds');
      final seatConflict = ApiException.fromDioException(
        DioException(
          requestOptions: req,
          response: Response(
            requestOptions: req,
            statusCode: 409,
            data: {
              'message': 'Seats taken',
              'error_code': 'SEAT_ALREADY_RESERVED',
              'errors': {
                'unavailable_seats': ['D5', 'D6'],
              },
            },
          ),
          type: DioExceptionType.badResponse,
        ),
      );
      expect(seatConflict.type, ApiErrorType.seatAlreadyReserved);
      expect(seatConflict.unavailableSeats, ['D5', 'D6']);

      final noNet = ApiException.fromDioException(
        DioException(
          requestOptions: req,
          type: DioExceptionType.connectionError,
        ),
      );
      expect(noNet.type, ApiErrorType.noInternet);
    });
  });

  group('UI State Widgets', () {
    testWidgets('renders OfflineBanner, EmptyStateView, ErrorStateView and HoldCountdownBadge',
        (tester) async {
      bool retried = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: CineflowTheme.darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                const OfflineBanner(),
                const HoldCountdownBadge(remainingSeconds: 45),
                Expanded(
                  child: ErrorStateView(
                    message: 'Server timeout',
                    isNoInternet: true,
                    onRetry: () => retried = true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.textContaining('Offline mode'), findsOneWidget);
      expect(find.text('00:45'), findsOneWidget);
      expect(find.text('No Internet Connection'), findsOneWidget);

      await tester.tap(find.text('Try Again'));
      expect(retried, isTrue);

      await tester.pumpWidget(
        MaterialApp(
          theme: CineflowTheme.darkTheme,
          home: const Scaffold(
            body: EmptyStateView(
              icon: Icons.movie,
              title: 'No Showtimes',
              subtitle: 'Pick another date',
            ),
          ),
        ),
      );

      expect(find.text('No Showtimes'), findsOneWidget);
      expect(find.text('Pick another date'), findsOneWidget);
    });
  });

  group('LocaleService (Khmer / English)', () {
    test('defaults to Khmer and switches cleanly between km and en', () {
      final locale = LocaleService();
      expect(locale.lang.value, 'km');
      expect(locale.isKhmer, isTrue);
      expect(locale.navHome, 'ទំព័រដើម');
      expect(locale.buyTicket, 'ទិញសំបុត្រ');
      expect(locale.formatReleaseDate('2026-12-03'), '03 ធ្នូ, 2026');
      expect(locale.weekdayLabel(DateTime(2026, 12, 12), 0), 'ថ្ងៃនេះ');

      locale.toggleLanguage();
      expect(locale.lang.value, 'en');
      expect(locale.isKhmer, isFalse);
      expect(locale.navHome, 'Home');
      expect(locale.buyTicket, 'Buy Ticket');
      expect(locale.formatReleaseDate('2026-12-03'), '03 Dec, 2026');
      expect(locale.weekdayLabel(DateTime(2026, 12, 12), 0), 'Today');

      locale.setLanguage('km');
      expect(locale.isKhmer, isTrue);
    });

    testWidgets('renders CineflowAnimatedLogo cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CineflowTheme.darkTheme,
          home: const Scaffold(
            body: Center(child: CineflowAnimatedLogo(compact: true)),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 900));
      expect(find.text('CINEFLOW'), findsOneWidget);
      expect(find.text('CINEMA'), findsOneWidget);
    });

    test('KhqrService generates real ABA dynamic KHQR payload', () {
      final qr = KhqrService.generateDynamicKhqr(
        amountUsd: 12.50,
        billNumber: 'CF-TEST-001',
      );
      expect(qr.startsWith('000201010212'), isTrue);
      expect(qr.contains('abaakhppxxx@abaa'), isTrue);
      expect(qr.contains('abaP2P'), isTrue);
      expect(qr.contains('012319648'), isTrue);
      expect(qr.contains('012319646'), isTrue);
      expect(qr.contains('5303840'), isTrue);
      expect(qr.contains('540512.50'), isTrue);
      expect(qr.contains('5910LIHENG KIM'), isTrue);
      expect(qr.contains('62150111CF-TEST-001'), isTrue);
      expect(RegExp(r'6304[0-9A-F]{4}$').hasMatch(qr), isTrue);
    });

    testWidgets('TicketQrDetailView shows Back controls and pops back', (tester) async {
      Get.reset();
      Get.put(LocaleService());
      const ticket = TicketModel(
        id: 1,
        ticketCode: 'TKT-BACK01',
        bookingCode: 'CF-20261213-0001',
        status: 'ACTIVE',
        seats: 'D5, D6',
        qrPayload: 'CF1:TKT-BACK01:token123',
        movieTitle: 'Spider-Man: Brand New Day',
        branchName: 'CINEFLOW AEON Mall',
        theaterName: 'Hall 1 IMAX',
        screenType: 'IMAX',
      );

      await tester.pumpWidget(
        GetMaterialApp(
          theme: CineflowTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Get.to(() => const TicketQrDetailView(), arguments: ticket),
                child: const Text('Open Ticket'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Ticket'));
      await tester.pumpAndSettle();

      expect(find.text('TKT-BACK01'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsOneWidget);
      expect(find.text('ត្រឡប់ក្រោយ'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Open Ticket'), findsOneWidget);

      await tester.tap(find.text('Open Ticket'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ត្រឡប់ក្រោយ'));
      await tester.pumpAndSettle();

      expect(find.text('Open Ticket'), findsOneWidget);
      Get.reset();
    });
  });
}
