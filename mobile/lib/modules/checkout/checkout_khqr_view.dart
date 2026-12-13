import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/services/khqr_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/booking_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';

class CheckoutKhqrView extends StatefulWidget {
  const CheckoutKhqrView({super.key});

  @override
  State<CheckoutKhqrView> createState() => _CheckoutKhqrViewState();
}

class _CheckoutKhqrViewState extends State<CheckoutKhqrView> {
  late BookingModel _booking;
  late PaymentModel _payment;
  Timer? _pollTimer;
  Timer? _countdownTimer;
  int _remainingSeconds = 300;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    final args = Map<String, dynamic>.from(Get.arguments as Map);
    _booking = args['booking'] as BookingModel;
    _payment = args['payment'] as PaymentModel;

    final expiresAt = DateTime.tryParse(_payment.expiresAtUtc ?? '');
    _remainingSeconds = expiresAt != null
        ? expiresAt.difference(DateTime.now().toUtc()).inSeconds.clamp(0, 600)
        : 300;

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remainingSeconds = (_remainingSeconds - 1).clamp(0, 9999));
      if (_remainingSeconds <= 0) {
        _countdownTimer?.cancel();
        _pollTimer?.cancel();
      }
    });

    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollStatus());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollStatus() async {
    if (_checking || _payment.status == 'PAID') return;
    _checking = true;
    try {
      final latest = await Get.find<BookingRepository>().checkPaymentStatus(_payment.paymentUuid);
      if (!mounted) return;
      setState(() => _payment = latest);
      if (latest.status == 'PAID') {
        _pollTimer?.cancel();
        _countdownTimer?.cancel();
        Get.offNamed(AppRoutes.bookingConfirmed, arguments: {
          'booking': _booking,
          'payment': latest,
        });
      }
    } catch (_) {
      // Silent retry on next poll tick
    } finally {
      _checking = false;
    }
  }

  Future<void> _simulate(String outcome) async {
    try {
      final updated = await Get.find<BookingRepository>()
          .simulateSandboxPayment(_payment.paymentUuid, outcome);
      if (!mounted) return;
      setState(() => _payment = updated);
      if (updated.status == 'PAID') {
        _pollTimer?.cancel();
        _countdownTimer?.cancel();
        Get.offNamed(AppRoutes.bookingConfirmed, arguments: {
          'booking': _booking,
          'payment': updated,
        });
      }
    } on ApiException catch (e) {
      Get.snackbar('Simulation Error', e.message,
          backgroundColor: Colors.red.shade900, colorText: Colors.white);
    }
  }

  String get _effectiveKhqrPayload {
    final serverQr = _payment.khqrPayload;
    if (serverQr != null && serverQr.contains('abaakhppxxx@abaa')) {
      return serverQr;
    }
    final amountUsd = double.tryParse(_payment.amountUsdEquivalent) ??
        double.tryParse(_payment.amount) ??
        0;
    return KhqrService.generateDynamicKhqr(
      amountUsd: amountUsd,
      billNumber: _booking.bookingCode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFailed = _payment.status == 'FAILED';
    final isExpired = _payment.status == 'EXPIRED' || _remainingSeconds <= 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KHQR Payment'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: HoldCountdownBadge(remainingSeconds: _remainingSeconds)),
          ),
        ],
      ),
      body: isExpired
          ? EmptyStateView(
              icon: Icons.timer_off_outlined,
              title: 'Payment Window Expired',
              subtitle: 'KHQR payment expired before verification. Your seats have been released.',
              actionLabel: 'Back to Home',
              onAction: () => Get.offAllNamed(AppRoutes.home),
            )
          : isFailed
              ? ErrorStateView(
                  title: 'Payment Failed',
                  message: 'Your KHQR transaction was declined or failed.',
                  onRetry: () => Get.offAllNamed(AppRoutes.home),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        'Scan with Bakong or Any KHQR App',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Order ${_booking.bookingCode} · Seats: ${_booking.seatCodes.join(', ')}',
                        style: const TextStyle(color: CineflowTheme.textSecondary),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x55000000),
                              blurRadius: 24,
                              offset: Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                              color: const Color(0xFFE1232E),
                              child: const Center(
                                child: Text(
                                  'KHQR',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 3,
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                              child: Column(
                                children: [
                                  const Text(
                                    KhqrService.merchantName,
                                    style: TextStyle(
                                      color: Color(0xFF0F172A),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'ABA Bank · ${KhqrService.merchantCity}',
                                    style: TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    _payment.currency == 'KHR'
                                        ? '${CurrencyFormatter.formatKhr(_payment.amount)}  (${CurrencyFormatter.formatUsd(_payment.amountUsdEquivalent)})'
                                        : CurrencyFormatter.formatUsd(_payment.amount),
                                    style: const TextStyle(
                                      color: Colors.black,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Divider(color: Color(0xFFE2E8F0), height: 1),
                                  ),
                                  QrImageView(
                                    data: _effectiveKhqrPayload,
                                    size: 215,
                                    backgroundColor: Colors.white,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Bill: ${_booking.bookingCode}',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: CineflowTheme.accentGold),
                          ),
                          SizedBox(width: 10),
                          Text('Waiting for provider verification...',
                              style: TextStyle(color: CineflowTheme.textSecondary)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: _pollStatus,
                        icon: const Icon(Icons.sync),
                        label: const Text('Check Verification Status'),
                      ),
                      if (AppConfig.enableSandboxSimulator && _payment.provider == 'SANDBOX') ...[
                        const SizedBox(height: 24),
                        const Divider(),
                        const Text('Sandbox Payment Simulator (Non-Production)',
                            style: TextStyle(color: CineflowTheme.accentGold, fontSize: 12)),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: CineflowTheme.stateSuccess),
                                onPressed: () => _simulate('PAID'),
                                child: const Text('Simulate PAID'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(backgroundColor: CineflowTheme.stateDanger),
                                onPressed: () => _simulate('FAILED'),
                                child: const Text('Simulate FAIL'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}
