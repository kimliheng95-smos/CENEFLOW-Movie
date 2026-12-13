import 'package:intl/intl.dart';
import '../config/app_config.dart';

class DateTimeFormatter {
  DateTimeFormatter._();

  /// Converts an ISO-8601 UTC timestamp string into Asia/Phnom_Penh (UTC+7).
  static DateTime? toPhnomPenh(String? isoUtc) {
    if (isoUtc == null || isoUtc.isEmpty) return null;
    final parsed = DateTime.tryParse(isoUtc);
    if (parsed == null) return null;
    return parsed.toUtc().add(
          const Duration(hours: AppConfig.phnomPenhUtcOffsetHours),
        );
  }

  static String formatShowtime(String? isoUtc) {
    final local = toPhnomPenh(isoUtc);
    if (local == null) return '--:--';
    return DateFormat('EEE, dd MMM · hh:mm a').format(local);
  }

  static String formatTimeOnly(String? isoUtc) {
    final local = toPhnomPenh(isoUtc);
    if (local == null) return '--:--';
    return DateFormat('hh:mm a').format(local);
  }

  static String formatCountdown(int remainingSeconds) {
    final clamped = remainingSeconds < 0 ? 0 : remainingSeconds;
    final mins = (clamped ~/ 60).toString().padLeft(2, '0');
    final secs = (clamped % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}
