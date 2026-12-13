import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/booking_model.dart';
import '../../data/models/seat_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../routes/app_routes.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';

class BookingSummaryView extends StatefulWidget {
  const BookingSummaryView({super.key});

  @override
  State<BookingSummaryView> createState() => _BookingSummaryViewState();
}

class _BookingSummaryViewState extends State<BookingSummaryView> {
  late final SeatHoldModel _hold;
  late final SeatMapData? _seatMap;
  final _promoCtrl = TextEditingController();

  Timer? _timer;
  int _remainingSeconds = 300;
  String _currency = 'KHR';
  String? _appliedPromo;
  String _discountUsd = '0.00';
  String _finalUsd = '0.00';
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final args = Map<String, dynamic>.from(Get.arguments as Map);
    _hold = args['hold'] as SeatHoldModel;
    _seatMap = args['seatMap'] as SeatMapData?;
    _finalUsd = _hold.subtotalUsd;

    final expiresAt = DateTime.tryParse(_hold.expiresAtUtc);
    _remainingSeconds = expiresAt != null
        ? expiresAt.difference(DateTime.now().toUtc()).inSeconds.clamp(0, _hold.ttlSeconds)
        : _hold.ttlSeconds;

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remainingSeconds = (_remainingSeconds - 1).clamp(0, 9999));
      if (_remainingSeconds <= 0) {
        _timer?.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _promoCtrl.dispose();
    super.dispose();
  }

  Future<void> _applyPromo() async {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) return;
    try {
      final data = await Get.find<BookingRepository>().validatePromo(_hold.holdUuid, code);
      setState(() {
        _appliedPromo = data['promo_code']?.toString();
        _discountUsd = data['discount_usd']?.toString() ?? '0.00';
        _finalUsd = data['total_usd']?.toString() ?? _hold.subtotalUsd;
      });
      Get.snackbar('Promo Applied', 'Discount \$$_discountUsd applied!');
    } on ApiException catch (e) {
      Get.snackbar('Invalid Promo', e.message,
          backgroundColor: Colors.red.shade900, colorText: Colors.white);
    }
  }

  Future<void> _proceedToPayment() async {
    if (_remainingSeconds <= 0 || _isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      final idempotencyKey = 'mob_${_hold.holdUuid}_$_currency';
      final result = await Get.find<BookingRepository>().createBooking(
        holdUuid: _hold.holdUuid,
        currency: _currency,
        idempotencyKey: idempotencyKey,
        promoCode: _appliedPromo,
      );
      Get.offNamed(AppRoutes.checkoutKhqr, arguments: {
        'booking': result.booking,
        'payment': result.payment,
      });
    } on ApiException catch (e) {
      if (e.type == ApiErrorType.bookingExpired) {
        setState(() => _remainingSeconds = 0);
      }
      Get.snackbar('Checkout Error', e.message,
          backgroundColor: Colors.red.shade900, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = _remainingSeconds <= 0;
    final rate = _seatMap?.usdToKhrRate ?? 4100.0;
    final finalKhr = ((double.tryParse(_finalUsd) ?? 0) * rate / 100).round() * 100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Summary'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: HoldCountdownBadge(remainingSeconds: _remainingSeconds)),
          ),
        ],
      ),
      body: expired
          ? EmptyStateView(
              icon: Icons.timer_off_outlined,
              title: 'Booking Expired',
              subtitle: 'Your 5-minute seat reservation expired and seats were released.',
              actionLabel: 'Select Seats Again',
              onAction: () => Get.back(),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_seatMap?.movieTitle ?? 'Movie Booking',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text('${_seatMap?.branchName ?? ''} · ${_seatMap?.theaterName ?? ''}',
                              style: const TextStyle(color: CineflowTheme.textSecondary)),
                          const Divider(height: 24),
                          ..._hold.seats.map((s) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('${s.seatCode} (${s.seatType})'),
                                    Text(CurrencyFormatter.formatUsd(s.priceUsd)),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _promoCtrl,
                          decoration: const InputDecoration(hintText: 'Promo code (e.g. OPENING10)'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(minimumSize: const Size(100, 52)),
                        onPressed: _applyPromo,
                        child: const Text('Apply'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text('Payment Currency', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text('KHR (${CurrencyFormatter.formatKhr(finalKhr)})')),
                          selected: _currency == 'KHR',
                          onSelected: (_) => setState(() => _currency = 'KHR'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ChoiceChip(
                          label: Center(child: Text('USD (${CurrencyFormatter.formatUsd(_finalUsd)})')),
                          selected: _currency == 'USD',
                          onSelected: (_) => setState(() => _currency = 'USD'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _SummaryRow('Subtotal', CurrencyFormatter.formatUsd(_hold.subtotalUsd)),
                          _SummaryRow('Discount', '-${CurrencyFormatter.formatUsd(_discountUsd)}'),
                          const Divider(),
                          _SummaryRow(
                            'Total Payable',
                            _currency == 'KHR'
                                ? CurrencyFormatter.formatKhr(finalKhr)
                                : CurrencyFormatter.formatUsd(_finalUsd),
                            highlight: true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: expired
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _proceedToPayment,
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Proceed to KHQR Payment'),
                ),
              ),
            ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _SummaryRow(this.label, this.value, {this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                color: highlight ? CineflowTheme.textPrimary : CineflowTheme.textSecondary,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.normal,
              )),
          Text(value,
              style: TextStyle(
                color: highlight ? CineflowTheme.accentGold : CineflowTheme.textPrimary,
                fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
                fontSize: highlight ? 17 : 14,
              )),
        ],
      ),
    );
  }
}
