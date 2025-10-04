// lib/utils/time_utils.dart
import 'package:intl/intl.dart';

class TimeUtils {
  /// Convert UTC date string to local date string
  /// Input: "2024-10-04" (UTC)
  /// Output: "04 Oct 2024" (Local)
  static String formatDateFromUTC(String utcDateString) {
    if (utcDateString.isEmpty) return 'N/A';
    
    try {
      // Parse as UTC
      final utcDate = DateTime.parse(utcDateString + 'T00:00:00Z');
      // Convert to local
      final localDate = utcDate.toLocal();
      return DateFormat('dd MMM yyyy').format(localDate);
    } catch (e) {
      print('Error formatting date: $e');
      return utcDateString;
    }
  }

  /// Convert UTC time string to local time string
  /// Input: "14:30:00.000000000" (UTC)
  /// Output: "8:00 PM" (Local, if IST +5:30)
  static String formatTimeFromUTC(String utcTimeString) {
    if (utcTimeString.isEmpty) return 'N/A';
    
    try {
      // Parse time components
      final parts = utcTimeString.split(':');
      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);
      final seconds = double.parse(parts[2]).toInt();
      
      // Create UTC datetime for today with that time
      final now = DateTime.now().toUtc();
      final utcDateTime = DateTime.utc(
        now.year, now.month, now.day,
        hours, minutes, seconds
      );
      
      // Convert to local
      final localDateTime = utcDateTime.toLocal();
      return DateFormat('h:mm a').format(localDateTime);
    } catch (e) {
      print('Error formatting time: $e');
      return utcTimeString;
    }
  }

  /// Convert UTC datetime to local datetime
  /// Input: "2024-10-04T14:30:00.000Z" (UTC)
  /// Output: "04 Oct 2024, 8:00 PM" (Local)
  static String formatDateTimeFromUTC(String utcDateTimeString) {
    if (utcDateTimeString.isEmpty) return 'N/A';
    
    try {
      final utcDateTime = DateTime.parse(utcDateTimeString);
      final localDateTime = utcDateTime.toLocal();
      return DateFormat('dd MMM yyyy, h:mm a').format(localDateTime);
    } catch (e) {
      print('Error formatting datetime: $e');
      return utcDateTimeString;
    }
  }

  /// Get current local date in UTC format for API
  /// Output: "2024-10-04"
  static String getCurrentDateForAPI() {
    final now = DateTime.now().toUtc();
    return DateFormat('yyyy-MM-dd').format(now);
  }

  /// Get current local time in UTC format for API
  /// Output: "14:30:00.000000000"
  static String getCurrentTimeForAPI() {
    final now = DateTime.now().toUtc();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');
    final millisecond = now.millisecond.toString().padLeft(3, '0');
    return '$hour:$minute:$second.${millisecond}000000';
  }
}