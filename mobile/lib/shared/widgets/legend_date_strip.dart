import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/services/locale_service.dart';
import '../../core/theme/cineflow_theme.dart';

/// Capsule date selector with signature CINEFLOW coral-violet glow gradient.
class LegendDateStrip extends StatelessWidget {
  final int daysCount;
  final String selectedDateStr;
  final ValueChanged<String> onSelectDate;
  final EdgeInsetsGeometry padding;

  const LegendDateStrip({
    super.key,
    this.daysCount = 6,
    required this.selectedDateStr,
    required this.onSelectDate,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  static String formatYmd(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final locale = Get.find<LocaleService>();
    return Obx(() {
      locale.lang.value;
      final now = locale.phnomPenhNow();
      return SizedBox(
        height: 82,
        child: ListView.separated(
          padding: padding,
          scrollDirection: Axis.horizontal,
          itemCount: daysCount,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, idx) {
            final dt = now.add(Duration(days: idx));
            final ymd = formatYmd(dt);
            final selected = ymd == selectedDateStr;
            return GestureDetector(
              onTap: () => onSelectDate(ymd),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 62,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  gradient: selected
                      ? const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            CineflowTheme.accentCrimson,
                            Color(0xFF931A64),
                          ],
                        )
                      : null,
                  color: selected ? null : CineflowTheme.bgSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? const Color(0x88FFFFFF) : CineflowTheme.borderGlass,
                    width: 1.0,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: CineflowTheme.accentCrimson.withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      locale.weekdayLabel(dt, idx),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                        color: selected ? const Color(0xFFFDF2F8) : CineflowTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      dt.day.toString().padLeft(2, '0'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: CineflowTheme.textPrimary,
                        height: 1.05,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      locale.monthShort(dt.month),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: selected ? const Color(0xFFFBCFE8) : CineflowTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    });
  }
}
