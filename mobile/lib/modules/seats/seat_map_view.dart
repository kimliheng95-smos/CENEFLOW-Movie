import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_time_formatter.dart';
import '../../data/models/seat_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/cinema_repository.dart';
import '../../shared/widgets/cineflow_state_widgets.dart';
import 'seat_map_controller.dart';

class SeatMapView extends StatefulWidget {
  const SeatMapView({super.key});

  @override
  State<SeatMapView> createState() => _SeatMapViewState();
}

class _SeatMapViewState extends State<SeatMapView> {
  late final SeatMapController _ctrl;
  Timer? _countdownTimer;
  int _remainingSeconds = 300;

  @override
  void initState() {
    super.initState();
    final showtimeId = Get.arguments as int;
    _ctrl = Get.put(
      SeatMapController(
        cinemaRepo: Get.find<CinemaRepository>(),
        bookingRepo: Get.find<BookingRepository>(),
        showtimeId: showtimeId,
      ),
      tag: 'seat_map_$showtimeId',
    );
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    Get.delete<SeatMapController>(tag: 'seat_map_${_ctrl.showtimeId}');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Get.find<LocaleService>();

    return Obx(() {
      locale.lang.value;
      final map = _ctrl.seatMap.value;

      return Scaffold(
        backgroundColor: CineflowTheme.bgPrimary,
        body: SafeArea(
          child: Column(
            children: [
              // Midnight Indigo Top Header with Countdown Pill
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: Get.back,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: CineflowTheme.bgSurface,
                          shape: BoxShape.circle,
                          border: Border.all(color: CineflowTheme.borderGlass),
                        ),
                        child: const Icon(Icons.arrow_back_rounded, size: 19, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            map?.movieTitle ?? locale.tr('Select Seats', 'ជ្រើសរើសកៅអី'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                          ),
                          if (map != null)
                            Text(
                              '${map.branchName} · ${map.theaterName} · ${DateTimeFormatter.formatShowtime(map.startsAtUtc)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: CineflowTheme.accentCyan, fontSize: 11.5),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _ctrl.loadSeatMap,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: CineflowTheme.bgSurface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: CineflowTheme.accentCrimson.withValues(alpha: 0.65)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: CineflowTheme.accentCrimson,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              DateTimeFormatter.formatCountdown(_remainingSeconds),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildBody(locale)),
            ],
          ),
        ),
        bottomNavigationBar: _buildBottomBar(locale),
      );
    });
  }

  Widget _buildBody(LocaleService locale) {
    if (_ctrl.isLoading.value) {
      return LoadingStateView(
        message: locale.tr('Loading live seat map...', 'កំពុងផ្ទុកផែនទីកៅអី...'),
      );
    }
    if (_ctrl.errorMessage.value != null) {
      return ErrorStateView(
        message: _ctrl.errorMessage.value!,
        isNoInternet: _ctrl.errorIsNoInternet.value,
        onRetry: _ctrl.loadSeatMap,
      );
    }
    final map = _ctrl.seatMap.value;
    if (map == null || map.seats.isEmpty) {
      return EmptyStateView(
        icon: Icons.event_seat_outlined,
        title: locale.tr('No Seats Configured', 'មិនមានកៅអី'),
        subtitle: locale.tr('This theater currently has no active seats.', 'សាលនេះមិនទាន់មានកៅអីនៅឡើយទេ។'),
        actionLabel: locale.tr('Back', 'ត្រលប់ក្រោយ'),
        onAction: Get.back,
      );
    }

    final seatByCoord = <String, SeatModel>{
      for (final s in map.seats) '${s.rowIndex}:${s.colIndex}': s,
    };
    final tierPrices = _extractTierPrices(map.seats);

    return Column(
      children: [
        if (_ctrl.conflictSeats.isNotEmpty)
          Container(
            width: double.infinity,
            color: const Color(0xFF450A0A),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text(
              locale.tr(
                'Seat(s) ${_ctrl.conflictSeats.join(', ')} already reserved. Choose another seat.',
                'កៅអី ${_ctrl.conflictSeats.join(', ')} ត្រូវបានកក់រួចហើយ។ សូមជ្រើសរើសកៅអីផ្សេងទៀត។',
              ),
              style: const TextStyle(color: CineflowTheme.stateDanger, fontSize: 12),
            ),
          ),
        const SizedBox(height: 8),
        // Signature Cyan-Violet Cinema Screen Projection Beam
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              SizedBox(
                height: 32,
                width: double.infinity,
                child: CustomPaint(painter: _ProjectionScreenPainter()),
              ),
              const Text(
                'CINEMA SCREEN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.4,
                  color: CineflowTheme.accentCyan,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: InteractiveViewer(
            minScale: 0.65,
            maxScale: 2.5,
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(map.totalRows, (r) {
                    String? rowLetter;
                    for (int c = 0; c < map.totalCols; c++) {
                      final s = seatByCoord['$r:$c'];
                      if (s != null) {
                        rowLetter = s.rowLabel;
                        break;
                      }
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            child: Text(
                              rowLetter ?? '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: CineflowTheme.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          ...List.generate(map.totalCols, (c) {
                            final seat = seatByCoord['$r:$c'];
                            if (seat == null) {
                              return const SizedBox(width: 34, height: 30);
                            }
                            return Obx(() => _CinemaChairTile(
                                  seat: seat,
                                  selected: _ctrl.selectedSeatIds.contains(seat.seatId),
                                  conflicted: _ctrl.conflictSeats.contains(seat.seatCode),
                                  onTap: () => _ctrl.toggleSeat(seat),
                                ));
                          }),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 18,
                            child: Text(
                              rowLetter ?? '',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: CineflowTheme.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ),
        // Selected Seats & Sculpted Indigo Tier Legend
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: CineflowTheme.bgSurface,
            border: Border(top: BorderSide(color: CineflowTheme.borderGlass)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    locale.selectedSeats,
                    style: const TextStyle(fontSize: 12.5, color: CineflowTheme.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Obx(() {
                      final list = _ctrl.selectedSeats;
                      return Text(
                        list.isEmpty ? '--' : list.map((s) => s.seatCode).join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: list.isEmpty ? CineflowTheme.textSecondary : CineflowTheme.accentGold,
                        ),
                      );
                    }),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(color: CineflowTheme.borderGlass, height: 1),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _PriceLegendItem(
                    borderColor: const Color(0xFF4F6496),
                    fillColor: const Color(0xFF1C243D),
                    title: locale.tr('Standard', 'ធម្មតា'),
                    priceUsd: tierPrices['STANDARD'],
                  ),
                  if (tierPrices.containsKey('VIP'))
                    _PriceLegendItem(
                      borderColor: CineflowTheme.accentGold,
                      fillColor: const Color(0xFF2B210B),
                      title: 'VIP',
                      priceUsd: tierPrices['VIP'],
                    ),
                  if (tierPrices.containsKey('COUPLE'))
                    _PriceLegendItem(
                      borderColor: CineflowTheme.couplePink,
                      fillColor: const Color(0xFF2D162F),
                      title: locale.tr('Couple', 'កៅអីគូ'),
                      priceUsd: tierPrices['COUPLE'],
                    ),
                  _PriceLegendItem(
                    borderColor: CineflowTheme.accentCrimson,
                    fillColor: CineflowTheme.accentCrimson,
                    title: locale.tr('Selected', 'បានរើស'),
                  ),
                  _PriceLegendItem(
                    borderColor: const Color(0xFF26304B),
                    fillColor: const Color(0xFF141928),
                    title: locale.tr('Booked', 'កក់រួច'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Map<String, double> _extractTierPrices(List<SeatModel> seats) {
    final result = <String, double>{};
    for (final s in seats) {
      result.putIfAbsent(s.seatType, () => s.priceUsd);
    }
    return result;
  }

  Widget _buildBottomBar(LocaleService locale) {
    return Obx(() {
      final count = _ctrl.selectedSeatIds.length;
      return SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: CineflowTheme.bgElevated,
            border: Border(top: BorderSide(color: CineflowTheme.borderGlass)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: CineflowTheme.bgPrimary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CineflowTheme.accentCrimson),
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: CineflowTheme.accentCrimson,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locale.summary,
                      style: const TextStyle(color: CineflowTheme.textSecondary, fontSize: 11.5),
                    ),
                    Text(
                      '${CurrencyFormatter.formatUsd(_ctrl.subtotalUsd)} · ${CurrencyFormatter.formatKhr(_ctrl.subtotalKhr)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: CineflowTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 118,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  ),
                  onPressed: count == 0 || _ctrl.isSubmitting.value ? null : _ctrl.holdAndProceed,
                  child: _ctrl.isSubmitting.value
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(locale.btnContinue, style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _ProjectionScreenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final beamPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0x3822D3EE), Color(0x0022D3EE)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    final beamPath = Path()
      ..moveTo(0, 14)
      ..quadraticBezierTo(size.width / 2, 0, size.width, 14)
      ..lineTo(size.width * 0.92, size.height)
      ..lineTo(size.width * 0.08, size.height)
      ..close();
    canvas.drawPath(beamPath, beamPaint);

    final arcPaint = Paint()
      ..shader = const LinearGradient(
        colors: [CineflowTheme.accentViolet, CineflowTheme.accentCyan, CineflowTheme.accentCrimson],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;

    final arcPath = Path()
      ..moveTo(0, 14)
      ..quadraticBezierTo(size.width / 2, 0, size.width, 14);
    canvas.drawPath(arcPath, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CinemaChairTile extends StatelessWidget {
  final SeatModel seat;
  final bool selected;
  final bool conflicted;
  final VoidCallback onTap;

  const _CinemaChairTile({
    required this.seat,
    required this.selected,
    required this.conflicted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color fill = const Color(0xFF1C243D);
    Color border = const Color(0xFF4F6496);

    if (conflicted) {
      fill = const Color(0xFF7F1D1D);
      border = CineflowTheme.stateDanger;
    } else if (selected) {
      fill = CineflowTheme.accentCrimson;
      border = Colors.white;
    } else if (seat.status == 'BOOKED' || seat.status == 'BLOCKED') {
      fill = const Color(0xFF141928);
      border = const Color(0xFF26304B);
    } else if (seat.status == 'HELD' && !seat.heldByMe) {
      fill = const Color(0xFF451A03);
      border = CineflowTheme.accentGold;
    } else if (seat.seatType == 'VIP') {
      fill = const Color(0xFF2B210B);
      border = CineflowTheme.accentGold;
    } else if (seat.seatType == 'COUPLE') {
      fill = const Color(0xFF2D162F);
      border = CineflowTheme.couplePink;
    }

    final disabled = !seat.isSelectable;
    final width = seat.seatType == 'COUPLE' ? 40.0 : 28.0;

    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: width,
        height: 28,
        margin: const EdgeInsets.symmetric(horizontal: 2.5),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(6),
            bottom: Radius.circular(9),
          ),
          border: Border.all(color: border, width: 1.3),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: CineflowTheme.accentCrimson.withValues(alpha: 0.45),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              left: 3,
              right: 3,
              bottom: 2,
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  color: border.withValues(alpha: selected ? 0.9 : 0.6),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            disabled
                ? Icon(
                    seat.status == 'BLOCKED' ? Icons.close : Icons.lock_outline,
                    size: 11,
                    color: CineflowTheme.textSecondary,
                  )
                : Text(
                    '${seat.seatNumber}',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : CineflowTheme.textPrimary,
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _PriceLegendItem extends StatelessWidget {
  final Color borderColor;
  final Color fillColor;
  final String title;
  final double? priceUsd;

  const _PriceLegendItem({
    required this.borderColor,
    required this.fillColor,
    required this.title,
    this.priceUsd,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 18,
          decoration: BoxDecoration(
            color: fillColor,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(5),
              bottom: Radius.circular(7),
            ),
            border: Border.all(color: borderColor, width: 1.3),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(fontSize: 10, color: CineflowTheme.textSecondary),
        ),
        if (priceUsd != null) ...[
          const SizedBox(height: 1),
          Text(
            CurrencyFormatter.formatUsd(priceUsd!),
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
          ),
        ],
      ],
    );
  }
}
