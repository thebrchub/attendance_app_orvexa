import 'package:flutter/material.dart';
import 'dart:async'; // Add this import for Timer
import '../services/api_service.dart';
import '../models/employee.dart';
import '../models/attendance.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import '../styles/app_theme.dart';
import '../styles/text_styles.dart';
import 'package:intl/intl.dart';
import '../utils/time_utils.dart';

class DashboardScreen extends StatefulWidget {
  final String employeeEmail;

  const DashboardScreen({required this.employeeEmail, super.key});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Employee? _employee;
  AttendanceRecord? _todayAttendance;
  bool _loading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    print("========================================");
    print("Dashboard initialized with email: ${widget.employeeEmail}");
    print("========================================");
    _loadData();
    
    // Auto-refresh every 10 seconds to check for approval status
    _startAutoRefresh();
  }
  
  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }
  
  Timer? _autoRefreshTimer;
  
  void _startAutoRefresh() {
    // Only refresh attendance data, not employee data
    // Refresh every 15 seconds instead of 10 to reduce load
    _autoRefreshTimer = Timer.periodic(Duration(seconds: 15), (timer) async {
      if (mounted && _employee != null && !_loading) {
        try {
          print("\n[Auto-Refresh] Checking attendance status...");
          final todayMap = await ApiService.instance.getTodayAttendance(_employee!.email);
          
          if (todayMap != null && mounted) {
            final today = AttendanceRecord.fromJson(todayMap);
            
            // Only update if status changed
            if (_todayAttendance?.attendanceStatus != today.attendanceStatus) {
              print("[Auto-Refresh] Status changed: ${_todayAttendance?.attendanceStatus} → ${today.attendanceStatus}");
              setState(() {
                _todayAttendance = today;
              });
              
              // Show notification when status changes
              if (today.attendanceStatus == 'CHECKED_IN') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("✓ Check-in approved! You can now check out."),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 3),
                  ),
                );
              } else if (today.attendanceStatus == 'PRESENT') {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("✓ Check-out approved! See you tomorrow."),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 3),
                  ),
                );
              }
            }
          }
        } catch (e) {
          print("[Auto-Refresh] Error: $e");
          // Silently fail - don't show errors during auto-refresh
        }
      }
    });
  }

  /// Load employee details and today's attendance
  Future<void> _loadData() async {
    // Don't reload if already loading
    // if (_loading) return;
    
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      print("\n--- LOADING EMPLOYEE DATA ---");
      print("Email: ${widget.employeeEmail}");
      
      // Get logged-in employee details (only if not cached)
      if (_employee == null) {
        final empMap = await ApiService.instance.getEmployeeDetails(widget.employeeEmail);
        
        print("Employee data received:");
        print(empMap);
        
        final emp = Employee.fromJson(empMap);
        print("Employee parsed: ${emp.name}, ${emp.email}");
        
        _employee = emp;
      }

      // Get today's attendance for this employee
      print("\n--- LOADING ATTENDANCE DATA ---");
      final todayMap = await ApiService.instance.getTodayAttendance(_employee!.email);
      
      print("Attendance data received:");
      print(todayMap);
      
      final today = todayMap != null ? AttendanceRecord.fromJson(todayMap) : null;
      
      if (today != null) {
        print("Attendance parsed: ${today.statusDisplay}");
      } else {
        print("No attendance record for today");
      }

      setState(() {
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
      
      // Only show snackbar if context is mounted
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error loading data: $e"),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }

    print("--- LOADING EMPLOYEE DATA ---");
    final empMap = await ApiService.instance.getEmployeeDetails(widget.employeeEmail);
    print("Employee API response: $empMap");
  }

  /// Handle Check-In / Check-Out button press
  Future<void> _handleButtonPress() async {
    if (_employee == null) return;

    try {
      setState(() => _loading = true);

      if (_todayAttendance == null) {
        print("\n--- CHECKING IN ---");
        print("Employee: ${_employee!.email}");
        
        final res = await ApiService.instance.checkIn(
          employeeEmail: _employee!.email,
          attendanceDate: DateTime.now().toUtc(), // Send UTC to backend
        );
        
        print("Check-in response:");
        print(res);
        
        setState(() {
          _todayAttendance = AttendanceRecord.fromJson(res);
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Check-in request sent. Waiting for HR approval."),
            backgroundColor: Colors.orange,
          ),
        );
      } else if (_todayAttendance!.checkOut == null && !_todayAttendance!.isPendingCheckOutApproval) {
        // Only allow checkout if check-in is approved (CHECKED_IN status)
        if (_todayAttendance!.attendanceStatus != 'CHECKED_IN') {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Please wait for HR to approve your check-in first."),
              backgroundColor: Colors.orange,
            ),
          );
          return;
        }
        
        print("\n--- CHECKING OUT ---");
        print("Employee: ${_employee!.email}");
        
        final res = await ApiService.instance.checkOut(
          employeeEmail: _employee!.email,
          attendanceDate: DateTime.now().toUtc(), // Send UTC to backend
        );
        
        print("Check-out response:");
        print(res);
        
        setState(() {
          _todayAttendance = AttendanceRecord(
            employeeEmail: _todayAttendance!.employeeEmail,
            attendanceDate: _todayAttendance!.attendanceDate,
            checkIn: _todayAttendance!.checkIn,
            checkOut: res["checkOut"],
            attendanceStatus: res["attendanceStatus"] ?? _todayAttendance!.attendanceStatus,
            otHours: (res["otHours"] ?? 0).toDouble(),
          );
        });
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Check-out request sent. Waiting for HR approval."),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e, stackTrace) {
      print("\n!!! ERROR IN CHECK-IN/OUT !!!");
      print("Error: $e");
      print("Stack trace: $stackTrace");
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _loading = false);
    }
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return "-";
    
    try {
      // Use the TimeUtils to convert UTC time to local
      return TimeUtils.formatTimeFromUTC(iso);
    } catch (e) {
      print("Error formatting time '$iso': $e");
      return iso;
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return "-";
    
    try {
      // Use the TimeUtils to convert UTC date to local
      return TimeUtils.formatDateFromUTC(dateString);
    } catch (e) {
      print("Error formatting date '$dateString': $e");
      return dateString;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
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
              SizedBox(height: 10),
              Text("Email: ${widget.employeeEmail}"),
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
    final isCheckedOut = _todayAttendance?.isCheckedOut ?? false;
    final isPendingCheckIn = _todayAttendance?.isPendingCheckInApproval ?? false;
    final isPendingCheckOut = _todayAttendance?.isPendingCheckOutApproval ?? false;
    final isApprovedCheckIn = _todayAttendance?.attendanceStatus == 'CHECKED_IN';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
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
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Employee Info
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryGreen.withOpacity(0.2),
                  child: const Icon(Icons.person, color: Colors.black87),
                ),
                title: Text(_employee!.name, style: AppTextStyles.headlineMedium),
                subtitle: Text(
                  "${_employee!.role} • ₹${NumberFormat('#,##,###').format(_employee!.baseSalary)}",
                  style: AppTextStyles.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Status message
            if (isPendingCheckIn)
              Card(
                color: Colors.orange[50],
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.pending, color: Colors.orange),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Check-In Pending Approval - Waiting for HR',
                          style: TextStyle(color: Colors.orange[900]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (isPendingCheckOut)
              Card(
                color: Colors.blue[50],
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.pending, color: Colors.blue),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Check-Out Pending Approval - Waiting for HR',
                          style: TextStyle(color: Colors.blue[900]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (isApprovedCheckIn && !isCheckedOut && !isPendingCheckOut)
              Card(
                color: Colors.green[50],
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Check-In Approved! You can now check out.',
                          style: TextStyle(color: Colors.green[900]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 20),

            // Big Check In / Out Button
            GestureDetector(
              onTap: isPendingCheckIn || isPendingCheckOut ? null : _handleButtonPress,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: !isCheckedIn
                      ? AppTheme.primaryGreen
                      : (isCheckedOut 
                          ? AppTheme.grey 
                          : (isPendingCheckIn || isPendingCheckOut 
                              ? Colors.orange 
                              : AppTheme.primaryRed)),
                  boxShadow: const [
                    BoxShadow(
                        color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  !isCheckedIn
                      ? "Check In"
                      : (isCheckedOut 
                          ? "Checked Out" 
                          : (isPendingCheckIn 
                              ? "Pending..." 
                              : (isPendingCheckOut 
                                  ? "Pending..." 
                                  : "Check Out"))),
                  style: AppTextStyles.buttonText,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Status
            Text(
              !isCheckedIn
                  ? "You haven't checked in today"
                  : (isCheckedOut ? "You have checked out" : "You are checked in"),
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 30),

            // Attendance Info
            if (isCheckedIn)
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Icon(Icons.login, color: Colors.green),
                          const SizedBox(height: 6),
                          Text("Check In", style: AppTextStyles.subtitle),
                          Text(
                            _formatTime(_todayAttendance?.checkIn),
                            style: AppTextStyles.bodyMedium,
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          const Icon(Icons.logout, color: Colors.red),
                          const SizedBox(height: 6),
                          Text("Check Out", style: AppTextStyles.subtitle),
                          Text(
                            _formatTime(_todayAttendance?.checkOut),
                            style: AppTextStyles.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 30),

            // History
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.history, color: Colors.blue),
                title: const Text("View Attendance History"),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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