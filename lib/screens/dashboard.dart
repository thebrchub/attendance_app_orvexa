import 'package:flutter/material.dart';
import 'dart:async';
import '../services/api_service.dart';
import '../models/employee.dart';
import '../models/attendance.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import '../styles/app_theme.dart';
import '../styles/text_styles.dart';
import 'package:intl/intl.dart';
import '../utils/time_utils.dart';
import '../utils/snackbar_utils.dart';

class DashboardScreen extends StatefulWidget {
  final String employeeEmail;

  const DashboardScreen({required this.employeeEmail, super.key});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Employee? _employee;
  AttendanceRecord? _todayAttendance;
  AttendanceRecord? _previousAttendance; // Track previous state for change detection
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    print("========================================");
    print("Dashboard initialized with email: ${widget.employeeEmail}");
    print("========================================");
    _loadData();
    
    // Auto-refresh every 15 seconds to check for approval status
    _startAutoRefresh();
  }
  
  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }
  
  Timer? _autoRefreshTimer;
  
  void _startAutoRefresh() {
    _autoRefreshTimer = Timer.periodic(Duration(seconds: 15), (timer) async {
      if (mounted && _employee != null && !_loading) {
        try {
          print("\n[Auto-Refresh] Checking attendance status...");
          final todayMap = await ApiService.instance.getTodayAttendance();
          
          if (todayMap != null && mounted) {
            final today = AttendanceRecord.fromJson(todayMap);
            
            // ✅ IMPROVED: Check for ANY changes, not just status
            bool hasChanges = false;
            String changeDescription = "";
            
            // Check if status changed
            if (_todayAttendance?.attendanceStatus != today.attendanceStatus) {
              hasChanges = true;
              changeDescription = "Status changed: ${_todayAttendance?.attendanceStatus} → ${today.attendanceStatus}";
            }
            
            // ✅ FIXED: Check if check-in time changed (including when it appears)
            if (_todayAttendance?.checkIn != today.checkIn) {
              hasChanges = true;
              if (changeDescription.isNotEmpty) changeDescription += ", ";
              changeDescription += "Check-in: ${_todayAttendance?.checkIn ?? 'null'} → ${today.checkIn ?? 'null'}";
            }
            
            // ✅ FIXED: Check if check-out time changed (including when it appears)
            if (_todayAttendance?.checkOut != today.checkOut) {
              hasChanges = true;
              if (changeDescription.isNotEmpty) changeDescription += ", ";
              changeDescription += "Check-out: ${_todayAttendance?.checkOut ?? 'null'} → ${today.checkOut ?? 'null'}";
            }
            
            if (hasChanges) {
              print("[Auto-Refresh] Changes detected: $changeDescription");
              
              final previousStatus = _todayAttendance?.attendanceStatus;
              final previousCheckIn = _todayAttendance?.checkIn;
              final previousCheckOut = _todayAttendance?.checkOut;
              
              setState(() {
                _previousAttendance = _todayAttendance;
                _todayAttendance = today;
              });
              
              // ✅ FIXED: Show appropriate notification based on what changed
              
              // Priority 1: Status change notifications (approval/rejection)
              if (previousStatus != today.attendanceStatus) {
                _handleStatusChange(previousStatus, today.attendanceStatus);
              }
              // Priority 2: Check-out time changes (manual check-out by HR)
              else if (previousCheckOut != today.checkOut) {
                if (previousCheckOut == null && today.checkOut != null) {
                  // Check-out time added
                  SnackbarUtils.showSuccess(
                    context,
                    'Check-out recorded at ${today.formattedCheckOut}',
                  );
                } else if (previousCheckOut != null && today.checkOut != null) {
                  // Check-out time changed
                  SnackbarUtils.showInfo(
                    context,
                    'Check-out time updated by HR to ${today.formattedCheckOut}',
                  );
                }
              }
              // Priority 3: Check-in time changes (manual check-in by HR)
              else if (previousCheckIn != today.checkIn) {
                if (previousCheckIn == null && today.checkIn != null) {
                  // Check-in time added
                  SnackbarUtils.showSuccess(
                    context,
                    'Check-in recorded at ${today.formattedCheckIn}',
                  );
                } else if (previousCheckIn != null && today.checkIn != null) {
                  // Check-in time changed
                  SnackbarUtils.showInfo(
                    context,
                    'Check-in time updated by HR to ${today.formattedCheckIn}',
                  );
                }
              }
            } else {
              print("[Auto-Refresh] No changes detected");
            }
          } else {
            print("[Auto-Refresh] No attendance data for today");
          }
        } catch (e) {
          print("[Auto-Refresh] Error: $e");
        }
      }
    });
  }

  /// Handle status change notifications
  void _handleStatusChange(String? previousStatus, String newStatus) {
    if (!mounted) return;

    switch (newStatus) {
      case 'CHECKED_IN':
        if (previousStatus == 'CHECK_IN_APPROVAL_REQUESTED') {
          SnackbarUtils.showSuccess(
            context,
            'Check-in approved! You are now checked in.',
          );
        }
        break;
      
      case 'CHECK_IN_REJECTED':
        SnackbarUtils.showRejection(
          context,
          'Check-in request rejected. Please contact HR if you think this is a mistake.',
          onContactHR: _showContactHRDialog,
        );
        break;
      
      case 'CHECKED_OUT':
        if (previousStatus == 'CHECK_OUT_APPROVAL_REQUESTED') {
          SnackbarUtils.showSuccess(
            context,
            'Check-out approved! See you tomorrow.',
          );
        }
        break;
      
      case 'CHECK_OUT_REJECTED':
        SnackbarUtils.showRejection(
          context,
          'Check-out request rejected. Please contact HR if you think this is a mistake.',
          onContactHR: _showContactHRDialog,
        );
        break;
    }
  }

  /// Show contact HR dialog
  void _showContactHRDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.support_agent, color: AppTheme.primaryGreen),
            SizedBox(width: 10),
            Text('Contact HR'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your request was rejected. Please contact your HR department for assistance.',
              style: TextStyle(fontSize: 16),
            ),
            SizedBox(height: 16),
            Text(
              'HR Contact Information:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('📧 Email: hr@company.com'),
            Text('📞 Phone: +91 XXX XXX XXXX'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  /// Load employee details and today's attendance
  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      print("\n--- LOADING EMPLOYEE DATA ---");
      
      // Get logged-in employee details (only if not cached)
      if (_employee == null) {
        final empMap = await ApiService.instance.getEmployeeDetails();
        
        print("Employee data received:");
        print(empMap);
        
        final emp = Employee.fromJson(empMap);
        print("Employee parsed: ${emp.name}, ${emp.email}");
        
        _employee = emp;
      }

      // Get today's attendance for this employee
      print("\n--- LOADING ATTENDANCE DATA ---");
      final todayMap = await ApiService.instance.getTodayAttendance();
      
      print("Attendance data received:");
      print(todayMap);
      
      final today = todayMap != null ? AttendanceRecord.fromJson(todayMap) : null;
      
      if (today != null) {
        print("Attendance parsed: ${today.statusDisplay}");
      } else {
        print("No attendance record for today");
      }

            setState(() {
        _previousAttendance = _todayAttendance;
        _todayAttendance = today;
        _loading = false;
      });
      
      print("\n--- DATA LOADED SUCCESSFULLY ---\n");
    } catch (e, stackTrace) {
      print("\n!!! ERROR LOADING DATA !!!");
      print("Error: $e");
      print("Stack trace: $stackTrace");
      
      setState(() {
        _loading = false;
        _errorMessage = e.toString();
      });
      
      if (mounted) {
        SnackbarUtils.showError(
          context,
          "Failed to load data. Please try again.",
        );
      }
    }
  }

  /// Handle Check-In / Check-Out button press
  Future<void> _handleButtonPress() async {
  if (_employee == null) return;

  try {
    setState(() => _loading = true);

    if (_todayAttendance == null || _todayAttendance!.attendanceStatus == 'CHECK_IN_REJECTED') {
      // Check-in
      print("\n--- CHECKING IN ---");
      print("Employee: ${_employee!.email}");
      
      final res = await ApiService.instance.checkIn();
      
      print("Check-in response:");
      print(res);
      
      setState(() {
        _todayAttendance = AttendanceRecord.fromJson(res);
      });
      
      // Check the status returned by backend
      if (_todayAttendance!.attendanceStatus == 'CHECK_IN_APPROVAL_REQUESTED') {
        SnackbarUtils.showPending(
          context,
          'Check-in request submitted. Awaiting HR approval...',
        );
      } else if (_todayAttendance!.attendanceStatus == 'CHECKED_IN') {
        SnackbarUtils.showSuccess(
          context,
          'Checked in successfully!',
        );
      }
      
    } else if (_todayAttendance!.checkOut == null && !_todayAttendance!.isPendingCheckOutApproval) {
      // Check-out
      // Only allow checkout if check-in is approved (CHECKED_IN status)
      if (_todayAttendance!.attendanceStatus != 'CHECKED_IN') {
        SnackbarUtils.showWarning(
          context,
          'Please wait for HR to approve your check-in first.',
        );
        setState(() => _loading = false);
        return;
      }
      
      print("\n--- CHECKING OUT ---");
      print("Employee: ${_employee!.email}");
      
      final res = await ApiService.instance.checkOut();
      
      print("Check-out response:");
      print(res);
      
      setState(() {
        _todayAttendance = AttendanceRecord.fromJson(res);
      });
      
      // Check the status returned by backend
      if (_todayAttendance!.attendanceStatus == 'CHECK_OUT_APPROVAL_REQUESTED') {
        SnackbarUtils.showPending(
          context,
          'Check-out request submitted. Awaiting HR approval...',
        );
      } else if (_todayAttendance!.attendanceStatus == 'CHECKED_OUT') {
        SnackbarUtils.showSuccess(
          context,
          'Checked out successfully!',
        );
      }
    }
  } catch (e, stackTrace) {
    print("\n!!! ERROR IN CHECK-IN/OUT !!!");
    print("Error: $e");
    print("Stack trace: $stackTrace");
    
    if (mounted) {
      // Extract the actual error message from Exception
      String errorMessage = e.toString();
      
      // Remove "Exception: " prefix if present
      if (errorMessage.startsWith('Exception: ')) {
        errorMessage = errorMessage.substring(11);
      }
      
      print("📋 Raw error message: '$errorMessage'");
      
      // Map backend errors to user-friendly messages
      String userMessage = _mapErrorToUserMessage(errorMessage);
      
      print("💬 User-friendly message: '$userMessage'");
      SnackbarUtils.showError(context, userMessage);
    }
  } finally {
    setState(() => _loading = false);
  }
}

/// Map backend error messages to user-friendly messages
String _mapErrorToUserMessage(String errorMessage) {
  // Convert to lowercase for case-insensitive matching
  final lowerError = errorMessage.toLowerCase();
  
  // Check-in errors
  if (lowerError.contains('check in time not started') || 
      lowerError.contains('check-in time not started') ||
      lowerError.contains('checkin time not started')) {
    return 'Check-in time has not started yet. Please try again during check-in hours.';
  }
  
  if (lowerError.contains('check in time over') || 
      lowerError.contains('check-in time over') ||
      lowerError.contains('check in time elapsed') ||
      lowerError.contains('check-in time elapsed') ||
      lowerError.contains('check in time has ended')) {
    return 'Check-in time has ended for today. Please contact HR for late check-in approval.';
  }
  
  // Check-out errors
  if (lowerError.contains('check out time not started') || 
      lowerError.contains('check-out time not started') ||
      lowerError.contains('checkout time not started')) {
    return 'Check-out time has not started yet. Please wait until check-out time begins.';
  }
  
  if (lowerError.contains('check out time over') || 
      lowerError.contains('check-out time over') ||
      lowerError.contains('checkout time over')) {
    return 'Check-out time has ended. Please contact HR.';
  }
  
  // Already marked errors
  if (lowerError.contains('already marked') || 
      lowerError.contains('attendance already marked') ||
      lowerError.contains('already checked in') ||
      lowerError.contains('already checked out')) {
    return 'Attendance already marked for today.';
  }
  
  // Check-in must be approved first
  if (lowerError.contains('must be checked in') ||
      lowerError.contains('not checked in') ||
      lowerError.contains('check in first')) {
    return 'You must be checked in before checking out.';
  }
  
  // Pending approval
  if (lowerError.contains('pending approval') ||
      lowerError.contains('awaiting approval') ||
      lowerError.contains('waiting for approval')) {
    return 'Your previous request is still pending HR approval.';
  }
  
  // Not found errors
  if (lowerError.contains('not found') || 
      lowerError.contains('employee not found')) {
    return 'Unable to process request. Please contact HR.';
  }
  
  // Unauthorized/Permission errors
  if (lowerError.contains('unauthorized') ||
      lowerError.contains('not authorized') ||
      lowerError.contains('permission denied')) {
    return 'You do not have permission to perform this action.';
  }
  
  // Validation errors
  if (lowerError.contains('validation failed') ||
      lowerError.contains('invalid data') ||
      lowerError.contains('invalid request')) {
    return 'Invalid request. Please try again or contact support.';
  }
  
  // Network/Connection errors
  if (lowerError.contains('network') ||
      lowerError.contains('connection') ||
      lowerError.contains('timeout') ||
      lowerError.contains('failed host lookup')) {
    return 'Network error. Please check your internet connection and try again.';
  }
  
  // Session/Token errors
  if (lowerError.contains('session expired') ||
      lowerError.contains('token expired') ||
      lowerError.contains('invalid token')) {
    return 'Your session has expired. Please login again.';
  }
  
  // Default: If no specific match, return the cleaned backend message
  // But make sure it's user-friendly
  if (errorMessage.length > 100) {
    return 'An error occurred. Please try again later.';
  }
  
  // Return the original message if it's short and might be meaningful
  return errorMessage.isEmpty ? 'An error occurred. Please try again.' : errorMessage;
}

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return "-";
    
    try {
      return TimeUtils.formatTimeFromUTC(iso);
    } catch (e) {
      print("Error formatting time '$iso': $e");
      return iso;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return "-";
    
    try {
      return TimeUtils.formatDateFromUTC(dateString);
    } catch (e) {
      print("Error formatting date '$dateString': $e");
      return dateString;
    }
  }

  /// Get status banner widget based on attendance status
  Widget? _getStatusBanner() {
    if (_todayAttendance == null) return null;

    final status = _todayAttendance!.attendanceStatus;

    switch (status) {
      case 'CHECK_IN_APPROVAL_REQUESTED':
        return _buildBanner(
          color: Colors.orange[50]!,
          icon: Icons.pending_outlined,
          iconColor: Colors.orange,
          title: 'Check-In Pending Approval',
          message: 'Your check-in request is awaiting HR approval.',
        );

      case 'CHECK_IN_REJECTED':
        return _buildBanner(
          color: Colors.red[50]!,
          icon: Icons.cancel_outlined,
          iconColor: Colors.red,
          title: 'Check-In Rejected',
          message: 'Your check-in request was rejected. Contact HR if this is a mistake.',
          action: TextButton.icon(
            onPressed: _showContactHRDialog,
            icon: Icon(Icons.support_agent, size: 18),
            label: Text('Contact HR'),
            style: TextButton.styleFrom(foregroundColor: Colors.red[900]),
          ),
        );

      case 'CHECKED_IN':
        if (_todayAttendance!.checkOut == null) {
          return _buildBanner(
            color: Colors.green[50]!,
            icon: Icons.check_circle_outline,
            iconColor: Colors.green,
            title: 'Check-In Approved',
            message: 'You are checked in. You can check out when done.',
          );
        }
        return null;

      case 'CHECK_OUT_APPROVAL_REQUESTED':
        return _buildBanner(
          color: Colors.blue[50]!,
          icon: Icons.pending_outlined,
          iconColor: Colors.blue,
          title: 'Check-Out Pending Approval',
          message: 'Your check-out request is awaiting HR approval.',
        );

      case 'CHECK_OUT_REJECTED':
        return _buildBanner(
          color: Colors.red[50]!,
          icon: Icons.cancel_outlined,
          iconColor: Colors.red,
          title: 'Check-Out Rejected',
          message: 'Your check-out request was rejected. Contact HR if this is a mistake.',
          action: TextButton.icon(
            onPressed: _showContactHRDialog,
            icon: Icon(Icons.support_agent, size: 18),
            label: Text('Contact HR'),
            style: TextButton.styleFrom(foregroundColor: Colors.red[900]),
          ),
        );

      case 'CHECKED_OUT':
        return _buildBanner(
          color: Colors.green[50]!,
          icon: Icons.check_circle_outline,
          iconColor: Colors.green,
          title: 'Checked Out',
          message: 'Your attendance for today has been recorded. See you tomorrow!',
        );

      default:
        return null;
    }
  }

  Widget _buildBanner({
    required Color color,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Card(
      color: color,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: iconColor.withOpacity(0.3)),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 28),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: iconColor.withOpacity(0.9),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        message,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (action != null) ...[
              SizedBox(height: 12),
              action,
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _employee == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Dashboard")),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text("Loading employee data..."),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Dashboard")),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                SizedBox(height: 20),
                Text(
                  "Error Loading Data",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red),
                ),
                SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _loadData,
                  child: Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_employee == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Dashboard")),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off, size: 64, color: Colors.grey),
              SizedBox(height: 20),
              Text("No employee logged in"),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadData,
                child: Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    final isCheckedIn = _todayAttendance != null && _todayAttendance!.attendanceStatus != 'NOT_MARKED';
    final isCheckedOut = _todayAttendance?.attendanceStatus == 'CHECKED_OUT';
    final isPendingCheckIn = _todayAttendance?.isPendingCheckInApproval ?? false;
    final isPendingCheckOut = _todayAttendance?.isPendingCheckOutApproval ?? false;
    final isCheckInRejected = _todayAttendance?.attendanceStatus == 'CHECK_IN_REJECTED';
    final isCheckOutRejected = _todayAttendance?.attendanceStatus == 'CHECK_OUT_REJECTED';
    final isApprovedCheckIn = _todayAttendance?.attendanceStatus == 'CHECKED_IN';

    // Determine button properties
    String buttonText;
    Color buttonColor;
    bool buttonEnabled;

    if (!isCheckedIn || isCheckInRejected) {
      buttonText = "Check In";
      buttonColor = AppTheme.primaryGreen;
      buttonEnabled = !isPendingCheckIn;
    } else if (isCheckedOut) {
      buttonText = "Checked Out";
      buttonColor = AppTheme.grey;
      buttonEnabled = false;
    } else if (isPendingCheckIn) {
      buttonText = "Pending\nApproval";
      buttonColor = Colors.orange;
      buttonEnabled = false;
    } else if (isPendingCheckOut) {
      buttonText = "Pending\nApproval";
      buttonColor = Colors.orange;
      buttonEnabled = false;
    } else if (isCheckOutRejected) {
      buttonText = "Check Out\nRejected";
      buttonColor = Colors.red;
      buttonEnabled = false;
    } else {
      buttonText = "Check Out";
      buttonColor = AppTheme.primaryRed;
      buttonEnabled = isApprovedCheckIn;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ProfileScreen(employeeEmail: _employee!.email),
                ),
              );
            },
            tooltip: 'Profile',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Employee Info Card
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppTheme.primaryGreen.withOpacity(0.2),
                      child: Text(
                        _employee!.name.isNotEmpty 
                            ? _employee!.name[0].toUpperCase() 
                            : 'E',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _employee!.name,
                            style: AppTextStyles.headlineMedium,
                          ),
                          SizedBox(height: 4),
                          Text(
                            _employee!.department,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: Colors.grey[700],
                            ),
                          ),
                          if (_employee!.role.isNotEmpty) ...[
                            SizedBox(height: 2),
                            Text(
                              _employee!.role,
                              style: AppTextStyles.subtitle.copyWith(
                                color: Colors.grey[600],
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Status Banner
            if (_getStatusBanner() != null) ...[
              _getStatusBanner()!,
              const SizedBox(height: 20),
            ],

            // Big Check In / Out Button
            GestureDetector(
              onTap: buttonEnabled ? _handleButtonPress : null,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: buttonEnabled ? buttonColor : buttonColor.withOpacity(0.6),
                  boxShadow: buttonEnabled ? [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    )
                  ] : [],
                ),
                alignment: Alignment.center,
                child: _loading && _employee != null
                    ? CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 3,
                      )
                    : Text(
                        buttonText,
                        style: AppTextStyles.buttonText.copyWith(
                          fontSize: buttonText.contains('\n') ? 20 : 24,
                        ),
                        textAlign: TextAlign.center,
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Status Text
            Text(
              !isCheckedIn
                  ? "Tap to check in for today"
                  : (isCheckedOut 
                      ? "You have checked out for today" 
                      : (isPendingCheckIn 
                          ? "Waiting for check-in approval" 
                          : (isPendingCheckOut 
                              ? "Waiting for check-out approval" 
                              : (isCheckInRejected
                                  ? "Check-in rejected - Contact HR"
                                  : (isCheckOutRejected
                                      ? "Check-out rejected - Contact HR"
                                      : "You are checked in"))))),
              style: AppTextStyles.bodyMedium.copyWith(
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            // Attendance Info Card
            if (isCheckedIn && _todayAttendance?.attendanceStatus != 'CHECK_IN_REJECTED')
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Today's Date
                      Text(
                        "Today's Attendance",
                        style: AppTextStyles.headlineSmall,
                      ),
                      SizedBox(height: 4),
                      Text(
                        _formatDate(_todayAttendance?.attendanceDate),
                        style: AppTextStyles.subtitle.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 20),
                      
                      // Check-In and Check-Out Times
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          // Check-In
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.green[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.green.withOpacity(0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.login,
                                    color: Colors.green,
                                    size: 32,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    "Check In",
                                    style: AppTextStyles.subtitle.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    _todayAttendance?.formattedCheckIn ?? '--:--', 
                                    style: AppTextStyles.bodyLarge.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.green[900],
                                    ),
                                  ),
                                  if (isPendingCheckIn)
                                    Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text(
                                        "Pending",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.orange,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          SizedBox(width: 16),
                          
                          // Check-Out
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.red.withOpacity(0.3),
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.logout,
                                    color: Colors.red,
                                    size: 32,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    "Check Out",
                                    style: AppTextStyles.subtitle.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    _todayAttendance?.formattedCheckOut ?? '--:--',
                                    style: AppTextStyles.bodyLarge.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.red[900],
                                    ),
                                  ),
                                  if (isPendingCheckOut)
                                    Padding(
                                      padding: EdgeInsets.only(top: 4),
                                      child: Text(
                                        "Pending",
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.orange,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      // Additional Info
                      if (_todayAttendance?.otHours != null && 
                          _todayAttendance!.otHours > 0) ...[
                        SizedBox(height: 16),
                        Divider(),
                        SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 20,
                              color: Colors.blue,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Overtime: ${_todayAttendance!.otHours.toStringAsFixed(1)} hours",
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.blue[900],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            
            if (isCheckedIn && _todayAttendance?.attendanceStatus != 'CHECK_IN_REJECTED')
              const SizedBox(height: 20),

            // Attendance History Card
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                leading: Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.history,
                    color: Colors.blue,
                    size: 28,
                  ),
                ),
                title: Text(
                  "View Attendance History",
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  "Check your past attendance records",
                  style: AppTextStyles.subtitle.copyWith(
                    color: Colors.grey[600],
                  ),
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 18,
                  color: Colors.grey[600],
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HistoryScreen(employeeEmail: _employee!.email),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}