import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/attendance.dart';
import '../models/employee.dart';
import '../styles/app_theme.dart';
import '../styles/text_styles.dart';
import '../utils/snackbar_utils.dart';

class HistoryScreen extends StatefulWidget {
  final String employeeEmail;

  const HistoryScreen({required this.employeeEmail, super.key});

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  List<AttendanceRecord> _attendanceHistory = [];
  Employee? _employee;
  String? _errorMessage;

  // Filter options
  String _selectedFilter = 'All'; // All, Present, Pending, Rejected

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      // Get employee details
      final empMap = await ApiService.instance.getEmployeeDetails();
      final emp = Employee.fromJson(empMap);

      // Get attendance history
      final historyList = await ApiService.instance.getAttendanceHistory();

      // Sort by date (most recent first)
      historyList.sort((a, b) {
        try {
          final dateA = DateTime.parse(a['details']['attendanceDate']);
          final dateB = DateTime.parse(b['details']['attendanceDate']);
          return dateB.compareTo(dateA);
        } catch (e) {
          return 0;
        }
      });

      final records = historyList
          .map((json) => AttendanceRecord.fromJson(json))
          .toList();

      setState(() {
        _employee = emp;
        _attendanceHistory = records;
        _loading = false;
      });
    } catch (e) {
      print("Error loading history: $e");
      setState(() {
        _loading = false;
        _errorMessage = e.toString();
      });

      if (mounted) {
        SnackbarUtils.showError(
          context,
          "Failed to load attendance history. Please try again.",
        );
      }
    }
  }

  List<AttendanceRecord> get _filteredRecords {
    switch (_selectedFilter) {
      case 'Present':
        return _attendanceHistory
            .where((r) => r.attendanceStatus == 'CHECKED_OUT' || 
                         r.attendanceStatus == 'CHECKED_IN')
            .toList();
      case 'Pending':
        return _attendanceHistory
            .where((r) => r.isPendingCheckInApproval || 
                         r.isPendingCheckOutApproval)
            .toList();
      case 'Rejected':
        return _attendanceHistory
            .where((r) => r.isCheckInRejected || r.isCheckOutRejected)
            .toList();
      default:
        return _attendanceHistory;
    }
  }

  Widget _buildFilterChip(String label) {
    final isSelected = _selectedFilter == label;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = label;
        });
      },
      backgroundColor: Colors.grey[200],
      selectedColor: AppTheme.primaryGreen.withOpacity(0.3),
      checkmarkColor: AppTheme.primaryGreen,
      labelStyle: TextStyle(
        color: isSelected ? AppTheme.primaryGreen : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceCard(AttendanceRecord record) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: record.statusColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: InkWell(
        onTap: () => _showRecordDetails(record),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date and Status Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 18,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 8),
                      Text(
                        record.formattedDate,
                        style: AppTextStyles.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: record.statusColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          record.statusIcon,
                          size: 16,
                          color: record.statusColor,
                        ),
                        SizedBox(width: 6),
                        Text(
                          record.statusDisplay,
                          style: TextStyle(
                            color: record.statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              Divider(height: 1),
              SizedBox(height: 12),
              
              // Time Details
              Row(
                children: [
                  Expanded(
                    child: _buildTimeInfo(
                      'Check In',
                      record.formattedCheckIn,
                      Icons.login,
                      Colors.green,
                      isPending: record.isPendingCheckInApproval,
                      isRejected: record.isCheckInRejected,
                    ),
                  ),
                  Container(
                    height: 40,
                    width: 1,
                    color: Colors.grey[300],
                  ),
                  Expanded(
                    child: _buildTimeInfo(
                      'Check Out',
                      record.formattedCheckOut,
                      Icons.logout,
                      Colors.red,
                      isPending: record.isPendingCheckOutApproval,
                      isRejected: record.isCheckOutRejected,
                    ),
                  ),
                ],
              ),
              
              // Working Hours
              if (record.isComplete) ...[
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.access_time, size: 18, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Working Hours: ${record.formattedTotalHours}',
                        style: TextStyle(
                          color: Colors.blue[900],
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (record.otHours > 0) ...[
                        SizedBox(width: 12),
                        Text(
                          '(OT: ${record.otHours.toStringAsFixed(1)}h)',
                          style: TextStyle(
                            color: Colors.orange[900],
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeInfo(
    String label,
    String time,
    IconData icon,
    Color color, {
    bool isPending = false,
    bool isRejected = false,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: 2),
        Text(
          time,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isRejected ? Colors.red : Colors.black87,
          ),
        ),
        if (isPending)
          Text(
            'Pending',
            style: TextStyle(
              fontSize: 11,
              color: Colors.orange,
              fontStyle: FontStyle.italic,
            ),
          ),
        if (isRejected)
          Text(
            'Rejected',
            style: TextStyle(
              fontSize: 11,
              color: Colors.red,
              fontStyle: FontStyle.italic,
            ),
          ),
      ],
    );
  }

  void _showRecordDetails(AttendanceRecord record) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(record.statusIcon, color: record.statusColor, size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Attendance Details',
                        style: AppTextStyles.headlineSmall,
                      ),
                      Text(
                        record.formattedDate,
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SizedBox(height: 24),
            
            _buildDetailRow('Status', record.statusDisplay, record.statusColor),
            _buildDetailRow('Check In', record.formattedCheckIn, Colors.green),
            _buildDetailRow('Check Out', record.formattedCheckOut, Colors.red),
            
            if (record.isComplete)
              _buildDetailRow('Working Hours', record.formattedTotalHours, Colors.blue),
            
            if (record.otHours > 0)
              _buildDetailRow('Overtime', '${record.otHours.toStringAsFixed(1)} hours', Colors.orange),
            
            if (record.isCheckInRejected || record.isCheckOutRejected) ...[
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: Colors.red, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Request Rejected',
                          style: TextStyle(
                            color: Colors.red[900],
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Your ${record.isCheckInRejected ? "check-in" : "check-out"} request was rejected by HR. Please contact HR if you think this is a mistake.',
                      style: TextStyle(color: Colors.red[800]),
                    ),
                  ],
                ),
              ),
            ],
            
            SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, Color color) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 15,
              color: Colors.grey[700],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Attendance History')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Loading attendance history...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Attendance History')),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                SizedBox(height: 20),
                Text(
                  'Error Loading History',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 10),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.red),
                ),
                SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _loadHistory,
                  icon: Icon(Icons.refresh),
                  label: Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_employee == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Attendance History')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off, size: 64, color: Colors.grey),
              SizedBox(height: 20),
              Text('No employee found'),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadHistory,
                child: Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // Calculate stats
    final totalDays = _attendanceHistory.length;
    final presentDays = _attendanceHistory
        .where((r) => r.attendanceStatus == 'CHECKED_OUT')
        .length;
    final pendingDays = _attendanceHistory
        .where((r) => r.isPendingCheckInApproval || r.isPendingCheckOutApproval)
        .length;
    final rejectedDays = _attendanceHistory
        .where((r) => r.isCheckInRejected || r.isCheckOutRejected)
        .length;

    final filteredRecords = _filteredRecords;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance History'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadHistory,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadHistory,
        child: _attendanceHistory.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.inbox,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No attendance records yet',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[600],
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Your attendance history will appear here',
                      style: TextStyle(
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: EdgeInsets.all(16),
                children: [
                  // Employee Info
                  Card(
                    elevation: 2,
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
                              _employee!.initials,
                              style: TextStyle(
                                fontSize: 24,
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
                                  style: AppTextStyles.headlineSmall,
                                ),
                                Text(
                                  _employee!.department,
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 16),

                  // Statistics Cards
                  Row(
                    children: [
                      _buildStatCard('Total', totalDays.toString(), Icons.calendar_month, Colors.blue),
                      SizedBox(width: 8),
                      _buildStatCard('Present', presentDays.toString(), Icons.check_circle, Colors.green),
                    ],
                  ),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      _buildStatCard('Pending', pendingDays.toString(), Icons.pending, Colors.orange),
                      SizedBox(width: 8),
                      _buildStatCard('Rejected', rejectedDays.toString(), Icons.cancel, Colors.red),
                    ],
                  ),
                  SizedBox(height: 20),

                  // Filter Chips
                  Wrap(
                    spacing: 8,
                    children: [
                      _buildFilterChip('All'),
                      _buildFilterChip('Present'),
                      _buildFilterChip('Pending'),
                      _buildFilterChip('Rejected'),
                    ],
                  ),
                  SizedBox(height: 16),

                  // Attendance List
                  if (filteredRecords.isEmpty)
                    Center(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                          'No records found for this filter',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    )
                  else
                    ...filteredRecords.map((record) => _buildAttendanceCard(record)),
                ],
              ),
      ),
    );
  }
}