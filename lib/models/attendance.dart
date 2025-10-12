// lib/models/attendance.dart
import 'package:flutter/material.dart';
import '../utils/time_utils.dart';

class AttendanceRecord {
  final String employeeEmail;
  final String attendanceDate; // YYYY-MM-DD format (UTC)
  final String? checkIn; // LocalTime format: HH:MM:SS.nnnnnnnnn (UTC)
  final String? checkOut; // LocalTime format: HH:MM:SS.nnnnnnnnn (UTC)
  final String attendanceStatus;
  final double otHours;

  AttendanceRecord({
    required this.employeeEmail,
    required this.attendanceDate,
    this.checkIn,
    this.checkOut,
    required this.attendanceStatus,
    this.otHours = 0.0,
  });

  /// Parse from backend JSON response
  /// Backend format (from OpenAPI spec):
  /// {
  ///   "details": {
  ///     "employeeEmail": "string",
  ///     "attendanceDate": "2022-03-10"
  ///   },
  ///   "checkIn": "13:45:30.123456789",
  ///   "checkOut": "13:45:30.123456789",
  ///   "attendanceStatus": "NOT_MARKED",
  ///   "otHours": 0
  /// }
  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    final details = json['details'] as Map<String, dynamic>? ?? {};
    
    return AttendanceRecord(
      employeeEmail: details['employeeEmail'] as String? ?? '',
      attendanceDate: details['attendanceDate'] as String? ?? '',
      checkIn: json['checkIn'] as String?,
      checkOut: json['checkOut'] as String?,
      attendanceStatus: json['attendanceStatus'] as String? ?? 'NOT_MARKED',
      otHours: (json['otHours'] as num?)?.toDouble() ?? 0.0,
    );
  }

  /// Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'details': {
        'employeeEmail': employeeEmail,
        'attendanceDate': attendanceDate,
      },
      'checkIn': checkIn,
      'checkOut': checkOut,
      'attendanceStatus': attendanceStatus,
      'otHours': otHours,
    };
  }

  /// Check if checked in
  bool get isCheckedIn => checkIn != null && checkIn!.isNotEmpty;

  /// Check if checked out
  bool get isCheckedOut => 
      attendanceStatus == 'CHECKED_OUT' || 
      (checkOut != null && checkOut!.isNotEmpty && attendanceStatus != 'CHECK_OUT_REJECTED');

  /// Check if pending check-in approval
  bool get isPendingCheckInApproval =>
      attendanceStatus == 'CHECK_IN_APPROVAL_REQUESTED';

  /// Check if pending check-out approval
  bool get isPendingCheckOutApproval =>
      attendanceStatus == 'CHECK_OUT_APPROVAL_REQUESTED';

  /// Check if check-in was rejected
  bool get isCheckInRejected => attendanceStatus == 'CHECK_IN_REJECTED';

  /// Check if check-out was rejected
  bool get isCheckOutRejected => attendanceStatus == 'CHECK_OUT_REJECTED';

  /// Check if check-in was approved
  bool get isCheckInApproved => attendanceStatus == 'CHECKED_IN';

  /// Check if fully completed (checked in and out)
  bool get isComplete => attendanceStatus == 'CHECKED_OUT';

  /// Get user-friendly status display
  String get statusDisplay {
    switch (attendanceStatus) {
      case 'NOT_MARKED':
        return 'Not Marked';
      case 'CHECK_IN_APPROVAL_REQUESTED':
        return 'Check-In Pending';
      case 'CHECK_IN_REJECTED':
        return 'Check-In Rejected';
      case 'CHECKED_IN':
        return 'Checked In';
      case 'CHECK_OUT_APPROVAL_REQUESTED':
        return 'Check-Out Pending';
      case 'CHECKED_OUT':
        return 'Checked Out';
      case 'CHECK_OUT_REJECTED':
        return 'Check-Out Rejected';
      default:
        return attendanceStatus;
    }
  }

  /// Get status color
  Color get statusColor {
    switch (attendanceStatus) {
      case 'NOT_MARKED':
        return const Color(0xFF9E9E9E); // Grey
      case 'CHECK_IN_APPROVAL_REQUESTED':
      case 'CHECK_OUT_APPROVAL_REQUESTED':
        return const Color(0xFFFFA726); // Orange
      case 'CHECK_IN_REJECTED':
      case 'CHECK_OUT_REJECTED':
        return const Color(0xFFE53935); // Red
      case 'CHECKED_IN':
        return const Color(0xFF66BB6A); // Green
      case 'CHECKED_OUT':
        return const Color(0xFF42A5F5); // Blue
      default:
        return const Color(0xFF9E9E9E); // Grey
    }
  }

  /// Get status icon
  IconData get statusIcon {
    switch (attendanceStatus) {
      case 'NOT_MARKED':
        return Icons.schedule;
      case 'CHECK_IN_APPROVAL_REQUESTED':
      case 'CHECK_OUT_APPROVAL_REQUESTED':
        return Icons.pending;
      case 'CHECK_IN_REJECTED':
      case 'CHECK_OUT_REJECTED':
        return Icons.cancel;
      case 'CHECKED_IN':
        return Icons.check_circle;
      case 'CHECKED_OUT':
        return Icons.done_all;
      default:
        return Icons.help_outline;
    }
  }

  /// Get formatted date (converts UTC to local)
  String get formattedDate {
    if (attendanceDate.isEmpty) return 'N/A';
    
    try {
      // ✅ Convert UTC date to local format using TimeUtils
      return TimeUtils.formatDateFromUTC(attendanceDate);
    } catch (e) {
      print('Error formatting date: $e');
      return attendanceDate;
    }
  }

  /// Get formatted check-in time (converts UTC to local)
  String get formattedCheckIn {
    if (checkIn == null || checkIn!.isEmpty) return '--:--';
    
    try {
      // ✅ Convert UTC time to local format using TimeUtils
      return TimeUtils.formatTimeFromUTC(checkIn);
    } catch (e) {
      print('Error formatting check-in time: $e');
      return '--:--';
    }
  }

  /// Get formatted check-out time (converts UTC to local)
  String get formattedCheckOut {
    if (checkOut == null || checkOut!.isEmpty) return '--:--';
    
    try {
      // ✅ Convert UTC time to local format using TimeUtils
      return TimeUtils.formatTimeFromUTC(checkOut);
    } catch (e) {
      print('Error formatting check-out time: $e');
      return '--:--';
    }
  }

  /// Calculate total working hours (handles UTC times)
  double get totalHours {
    if (checkIn == null || checkOut == null) return 0.0;
    
    try {
      final checkInParts = checkIn!.split(':');
      final checkOutParts = checkOut!.split(':');
      
      if (checkInParts.length >= 2 && checkOutParts.length >= 2) {
        final checkInHour = int.parse(checkInParts[0]);
        final checkInMinute = int.parse(checkInParts[1]);
        final checkInSecond = checkInParts.length > 2 
            ? int.parse(checkInParts[2].split('.')[0]) 
            : 0;
        
        final checkOutHour = int.parse(checkOutParts[0]);
        final checkOutMinute = int.parse(checkOutParts[1]);
        final checkOutSecond = checkOutParts.length > 2 
            ? int.parse(checkOutParts[2].split('.')[0]) 
            : 0;
        
        final checkInMinutes = checkInHour * 60 + checkInMinute + checkInSecond / 60;
        final checkOutMinutes = checkOutHour * 60 + checkOutMinute + checkOutSecond / 60;
        
        var diffMinutes = checkOutMinutes - checkInMinutes;
        
        // Handle overnight shift (if check-out is next day)
        if (diffMinutes < 0) {
          diffMinutes += 24 * 60;
        }
        
        return diffMinutes / 60; // Convert to hours
      }
    } catch (e) {
      print('Error calculating total hours: $e');
    }
    
    return 0.0;
  }

  /// Get formatted total hours
  String get formattedTotalHours {
    final hours = totalHours;
    if (hours == 0) return '0h 0m';
    
    final h = hours.floor();
    final m = ((hours - h) * 60).round();
    
    return '${h}h ${m}m';
  }

  /// Copy with method for updating fields
  AttendanceRecord copyWith({
    String? employeeEmail,
    String? attendanceDate,
    String? checkIn,
    String? checkOut,
    String? attendanceStatus,
    double? otHours,
  }) {
    return AttendanceRecord(
      employeeEmail: employeeEmail ?? this.employeeEmail,
      attendanceDate: attendanceDate ?? this.attendanceDate,
      checkIn: checkIn ?? this.checkIn,
      checkOut: checkOut ?? this.checkOut,
      attendanceStatus: attendanceStatus ?? this.attendanceStatus,
      otHours: otHours ?? this.otHours,
    );
  }

  @override
  String toString() {
    return 'AttendanceRecord(email: $employeeEmail, date: $attendanceDate, status: $attendanceStatus)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceRecord &&
        other.employeeEmail == employeeEmail &&
        other.attendanceDate == attendanceDate;
  }

  @override
  int get hashCode => employeeEmail.hashCode ^ attendanceDate.hashCode;
}