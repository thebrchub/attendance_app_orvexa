import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/employee.dart';
import './login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String employeeEmail; // ✅ Pass from Dashboard

  const ProfileScreen({required this.employeeEmail, super.key});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Employee? _employee;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final empMap =
          await ApiService.instance.getEmployeeDetails(widget.employeeEmail);
      final emp = Employee.fromJson(empMap);

      setState(() {
        _employee = emp;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error loading profile: $e")),
      );
    }
  }

  Future<void> _logout() async {
    // No API, just go back to Login
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _employee == null ? null : _logout,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _employee == null
              ? const Center(child: Text("No employee found"))
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Name: ${_employee!.name}"),
                      const SizedBox(height: 12),
                      Text("Email: ${_employee!.email}"),
                      const SizedBox(height: 12),
                      Text("Phone: ${_employee!.mobile}"),
                      const SizedBox(height: 12),
                      Text("Role: ${_employee!.role}"),
                      const SizedBox(height: 12),
                      Text(
                          "Base Salary: ₹${_employee!.baseSalary.toStringAsFixed(0)}"),
                    ],
                  ),
                ),
    );
  }
}
