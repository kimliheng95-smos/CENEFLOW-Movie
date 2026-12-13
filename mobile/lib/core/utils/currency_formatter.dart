import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _khrFormat = NumberFormat('#,##0', 'en_US');

  static String formatUsd(dynamic amount) {
    final val = double.tryParse(amount?.toString() ?? '0') ?? 0;
    return '\$${val.toStringAsFixed(2)}';
  }

  static String formatKhr(dynamic amount) {
    final val = (double.tryParse(amount?.toString() ?? '0') ?? 0).round();
    return '${_khrFormat.format(val)} ៛';
  }
}
