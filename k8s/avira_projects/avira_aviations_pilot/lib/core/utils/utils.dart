import 'package:intl/intl.dart';

/// Normalises fuel type strings from the DB into canonical display labels.
/// The DB stores historical variants (jet-a, jet_a, Jet-A1, SAF, saf, etc.).
/// Always route fuel type strings through this — never compare raw strings.
String normaliseFuelTypeLabel(String raw) {
  final lower = raw.trim().toLowerCase();
  if (lower == 'jet-a' ||
      lower == 'jet_a' ||
      lower == 'jet-a1' ||
      lower == 'jeta' ||
      lower == 'jet a' ||
      lower == 'jet a1') {
    return 'Jet-A';
  }
  if (lower == 'avgas 100ll' ||
      lower == 'avgas100ll' ||
      lower == 'avgas' ||
      lower == '100ll' ||
      lower == 'avgas_100ll') {
    return 'Avgas 100LL';
  }
  if (lower == 'saf' || lower == 'sustainable aviation fuel') {
    return 'SAF';
  }
  return raw;
}

/// Centralized date formatting utilities for consistent date display across the app
class DateFormatter {
  static final DateFormat _shortDateFormat = DateFormat('MMM dd, yyyy');
  static final DateFormat _longDateFormat = DateFormat('MMMM dd, yyyy');
  static final DateFormat _timeFormat = DateFormat('hh:mm a');
  static final DateFormat _dateTimeFormat = DateFormat('MMM dd, yyyy hh:mm a');
  static final DateFormat _isoFormat = DateFormat('yyyy-MM-ddTHH:mm:ss');

  /// Formats date to short format (e.g., "Jan 15, 2024")
  static String formatShortDate(DateTime date) {
    return _shortDateFormat.format(date);
  }

  /// Formats date to long format (e.g., "January 15, 2024")
  static String formatLongDate(DateTime date) {
    return _longDateFormat.format(date);
  }

  /// Formats time (e.g., "02:30 PM")
  static String formatTime(DateTime date) {
    return _timeFormat.format(date);
  }

  /// Formats date and time (e.g., "Jan 15, 2024 02:30 PM")
  static String formatDateTime(DateTime date) {
    return _dateTimeFormat.format(date);
  }

  /// Formats date to ISO string
  static String formatIsoDate(DateTime date) {
    return _isoFormat.format(date);
  }

  /// Returns relative time string (e.g., "2 hours ago", "3 days ago")
  static String formatRelativeTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return years == 1 ? '1 year ago' : '$years years ago';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return months == 1 ? '1 month ago' : '$months months ago';
    } else if (difference.inDays > 0) {
      return difference.inDays == 1
          ? '1 day ago'
          : '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return difference.inHours == 1
          ? '1 hour ago'
          : '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return difference.inMinutes == 1
          ? '1 minute ago'
          : '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }

  /// Parses ISO date string to DateTime
  static DateTime? parseIsoDate(String dateString) {
    try {
      return DateTime.parse(dateString);
    } catch (e) {
      return null;
    }
  }
}
