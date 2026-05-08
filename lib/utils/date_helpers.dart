import 'package:intl/intl.dart';

/// Format a date as "May 8, 2026"
String formatDate(DateTime date) {
  return DateFormat('MMM d, yyyy').format(date);
}

/// Format a date as "May 8"
String formatDateShort(DateTime date) {
  return DateFormat('MMM d').format(date);
}

/// Format a date as "Thu, May 8"
String formatDateWithDay(DateTime date) {
  return DateFormat('EEE, MMM d').format(date);
}

/// Format amount with currency symbol.
String formatAmount(double amount, String currencySymbol) {
  if (amount >= 10000) {
    return '$currencySymbol${NumberFormat('#,##0').format(amount)}';
  }
  return '$currencySymbol${NumberFormat('#,##0.00').format(amount)}';
}

/// Check if two dates are the same day.
bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

/// Get the start of the current month.
DateTime startOfMonth([DateTime? date]) {
  final d = date ?? DateTime.now();
  return DateTime(d.year, d.month, 1);
}

/// Get the end of the current month.
DateTime endOfMonth([DateTime? date]) {
  final d = date ?? DateTime.now();
  return DateTime(d.year, d.month + 1, 0, 23, 59, 59);
}

/// Get a human-readable relative date label.
String getRelativeDateLabel(DateTime date) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final dateOnly = DateTime(date.year, date.month, date.day);

  final diff = today.difference(dateOnly).inDays;

  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  if (diff < 7) return DateFormat('EEEE').format(date);
  return formatDate(date);
}
