import 'package:intl/intl.dart';

/// Currency + date formatting helpers shared across screens.
///
/// All monetary values in Avira are stored as GBP — this utility centralises
/// the locale and decimal rules so we never get drift between screens.
class Money {
  Money._();

  static final NumberFormat _gbpInteger = NumberFormat('#,##0', 'en_GB');
  static final NumberFormat _gbpDecimal = NumberFormat('#,##0.00', 'en_GB');

  /// Formats a GBP value with a leading £ symbol.
  /// [decimals] = false renders whole pounds (used for totals on lists);
  /// [decimals] = true renders pence (used for per-litre prices).
  static String gbp(num value, {bool decimals = true}) {
    final fmt = decimals ? _gbpDecimal : _gbpInteger;
    return '£${fmt.format(value)}';
  }

  /// Formats a litre quantity with a trailing ` L` suffix and thousands separators.
  static String litres(num value) {
    return '${_gbpInteger.format(value)} L';
  }
}

/// Date formatters — all stored timestamps are UTC; convert to local before display.
class Dates {
  Dates._();

  static final DateFormat _full = DateFormat('dd MMM yyyy, HH:mm');
  static final DateFormat _date = DateFormat('dd MMM yyyy');
  static final DateFormat _csv = DateFormat('yyyy-MM-dd HH:mm');

  /// Long-form date+time in local timezone (e.g. "07 May 2026, 14:32").
  static String full(DateTime utc) => _full.format(utc.toLocal());

  /// Date only in local timezone.
  static String date(DateTime utc) => _date.format(utc.toLocal());

  /// CSV-friendly local timestamp.
  static String csv(DateTime utc) => _csv.format(utc.toLocal());
}
