// lib/utils/time_utils.dart
import 'package:intl/intl.dart';

class TimeUtils {
  /// Convert UTC time string (HH:MM:SS) to local time format (hh:mm AM/PM)
  static String formatTimeFromUTC(String? utcTime) {
    if (utcTime == null || utcTime.isEmpty || utcTime == '-') {
      return '-';
    }
    
    try {
      // Parse UTC time string (HH:MM:SS or HH:MM:SS.nnnnnnn)
      final parts = utcTime.split(':');
      if (parts.length < 2) return utcTime;
      
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      final second = parts.length > 2 ? int.parse(parts[2].split('.')[0]) : 0;
      
      // Create a DateTime in UTC
      final now = DateTime.now();
      final utcDateTime = DateTime.utc(
        now.year,
        now.month,
        now.day,
        hour,
        minute,
        second,
      );
      
      // Convert to local time
      final localDateTime = utcDateTime.toLocal();
      
      // Format as 12-hour time with AM/PM
      return DateFormat('hh:mm a').format(localDateTime);
    } catch (e) {
      print('Error formatting time from UTC: $utcTime - $e');
      return utcTime;
    }
  }
  
  /// Convert UTC date string (yyyy-MM-dd) to local date format
  static String formatDateFromUTC(String? utcDate) {
    if (utcDate == null || utcDate.isEmpty || utcDate == '-') {
      return '-';
    }
    
    try {
      // Parse UTC date
      final utcDateTime = DateTime.parse(utcDate + 'T00:00:00Z');
      
      // Convert to local
      final localDateTime = utcDateTime.toLocal();
      
      // Format as "dd MMM yyyy" (e.g., "12 Oct 2025")
      return DateFormat('dd MMM yyyy').format(localDateTime);
    } catch (e) {
      print('Error formatting date from UTC: $utcDate - $e');
      return utcDate;
    }
  }
  
  /// Get current date in API format (UTC: yyyy-MM-dd)
  static String getCurrentDateForAPI() {
    final now = DateTime.now().toUtc();
    return DateFormat('yyyy-MM-dd').format(now);
  }
  
  /// Get current time in API format (UTC: HH:mm:ss)
  static String getCurrentTimeForAPI() {
    final now = DateTime.now().toUtc();
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    final second = now.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
  
  /// Convert local DateTime to UTC time string for API (HH:mm:ss)
  static String convertLocalToUTCTime(DateTime localDateTime) {
    final utcDateTime = localDateTime.toUtc();
    final hour = utcDateTime.hour.toString().padLeft(2, '0');
    final minute = utcDateTime.minute.toString().padLeft(2, '0');
    final second = utcDateTime.second.toString().padLeft(2, '0');
    return '$hour:$minute:$second';
  }
  
  /// Convert local DateTime to UTC date string for API (yyyy-MM-dd)
  static String convertLocalToUTCDate(DateTime localDateTime) {
    final utcDateTime = localDateTime.toUtc();
    return DateFormat('yyyy-MM-dd').format(utcDateTime);
  }
}