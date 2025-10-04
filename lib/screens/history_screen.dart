import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../models/attendance.dart';
import '../models/employee.dart';

class HistoryScreen extends StatefulWidget {
  final String employeeEmail;

  const HistoryScreen({required this.employeeEmail, super.key});

  @override
  _HistoryScreenState createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  bool _loading = true;
  AttendanceRecord? _todayRecord;
  Employee? _employee;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _loading = true);

    try {
      // Get employee details
      final empMap = await ApiService.instance.getEmployeeDetails(widget.employeeEmail);
      final emp = Employee.fromJson(empMap);

      // Get today attendance
      final todayMap = await ApiService.instance.getTodayAttendance(emp.email);
      final today = todayMap != null ? AttendanceRecord.fromJson(todayMap) : null;

      setState(() {
        _employee = emp;
        _todayRecord = today;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error loading attendance: $e")),
      );
    }
  }

  String _formatDate(String ymd) {
    try {
      final dt = DateFormat('yyyy-MM-dd').parse(ymd);
      return DateFormat('dd MMM yyyy (EEE)').format(dt);
    } catch (_) {
      return ymd;
    }
  }

  String _formatTime(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    try {
      return DateFormat('hh:mm a').format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance History')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _employee == null
              ? const Center(child: Text('No employee found.'))
              : _todayRecord == null
                  ? Center(child: Text('No attendance recorded today.'))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        ListTile(
                          title: Text(_formatDate(_todayRecord!.attendanceDate)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Status: ${_todayRecord!.attendanceStatus}'),
                              Text('Check-in: ${_formatTime(_todayRecord!.checkIn)}'),
                              Text('Check-out: ${_formatTime(_todayRecord!.checkOut)}'),
                              Text('OT Hours: ${_todayRecord!.otHours.toStringAsFixed(2)}'),
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }
}
