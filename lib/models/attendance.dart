// lib/models/attendance.dart
import 'dart:convert';

class AttendanceRecord {
  final String employeeEmail;
  final String attendanceDate; // YYYY-MM-DD
  final String? checkIn; // HH:MM:SS.nnnnnnnnn or null
  final String? checkOut; // HH:MM:SS.nnnnnnnnn or null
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
  /// Backend format:
  /// {
  ///   "details": {
  ///     "employeeEmail": "string",
  ///     "attendanceDate": "2022-03-10"
  ///   },
  ///   "checkIn": "13:45:30.123456789" or null,
  ///   "checkOut": "13:45:30.123456789" or null,
  ///   "attendanceStatus": "NOT_MARKED" | "CHECKED_IN" | "CHECK_IN_APPROVAL_REQUESTED" | etc.,
  ///   "otHours": 0.1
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
  bool get isCheckedOut => checkOut != null && checkOut!.isNotEmpty;

  /// Check if pending check-in approval
  bool get isPendingCheckInApproval => 
      attendanceStatus == 'CHECK_IN_APPROVAL_REQUESTED';
  
  /// Check if pending check-out approval
  bool get isPendingCheckOutApproval => 
      attendanceStatus == 'CHECK_OUT_APPROVAL_REQUESTED';

  /// Get status display text
  String get statusDisplay {
    switch (attendanceStatus) {
      case 'NOT_MARKED':
        return 'Not Marked';
      case 'CHECKED_IN':
        return 'Checked In';
      case 'PRESENT':
        return 'Present';
      case 'ABSENT':
        return 'Absent';
      case 'LATE':
        return 'Late';
      case 'HALF_DAY':
        return 'Half Day';
      case 'CHECK_IN_APPROVAL_REQUESTED':
        return 'Check-In Pending Approval';
      case 'CHECK_OUT_APPROVAL_REQUESTED':
        return 'Check-Out Pending Approval';
      default:
        return attendanceStatus;
    }
  }

  @override
  String toString() => jsonEncode(toJson());
}