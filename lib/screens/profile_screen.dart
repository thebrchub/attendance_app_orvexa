import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../models/employee.dart';
import './login_screen.dart';
import '../styles/app_theme.dart';
import '../styles/text_styles.dart';
import '../utils/snackbar_utils.dart';

class ProfileScreen extends StatefulWidget {
  final String employeeEmail;

  const ProfileScreen({required this.employeeEmail, super.key});

  @override
  _ProfileScreenState createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Employee? _employee;
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final empMap = await ApiService.instance.getEmployeeDetails();
      final emp = Employee.fromJson(empMap);

      setState(() {
        _employee = emp;
        _loading = false;
      });
    } catch (e) {
      print("Error loading profile: $e");
      setState(() {
        _loading = false;
        _errorMessage = e.toString();
      });

      if (mounted) {
        SnackbarUtils.showError(
          context,
          "Failed to load profile. Please try again.",
        );
      }
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.logout, color: Colors.red),
            SizedBox(width: 10),
            Text('Logout'),
          ],
        ),
        content: Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      ApiService.instance.logout();
      
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    SnackbarUtils.showSuccess(context, '$label copied to clipboard!');
  }

  Widget _buildProfileHeader() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.primaryGreen,
              AppTheme.primaryGreen.withOpacity(0.7),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: EdgeInsets.all(24),
        child: Column(
          children: [
            // Avatar
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  _employee!.initials,
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            
            // Name
            Text(
              _employee!.name,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 4),
            
            // Department
            Text(
              _employee!.department,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            
            // Role
            if (_employee!.role.isNotEmpty && _employee!.role != 'Employee') ...[
              SizedBox(height: 4),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _employee!.role,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
            
            SizedBox(height: 8),
            
            // Employee ID
            Text(
              'ID: ${_employee!.id}',
              style: TextStyle(
                fontSize: 14,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.primaryGreen, size: 20),
                SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {bool copyable = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 20, color: AppTheme.primaryGreen),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          if (copyable)
            IconButton(
              icon: Icon(Icons.copy, size: 18),
              color: Colors.grey[600],
              onPressed: () => _copyToClipboard(value, label),
              tooltip: 'Copy',
            ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Divider(height: 1),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Profile"),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text("Loading profile..."),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Profile"),
        ),
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red),
                SizedBox(height: 20),
                Text(
                  "Error Loading Profile",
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
                  onPressed: _loadProfile,
                  icon: Icon(Icons.refresh),
                  label: Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_employee == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text("Profile"),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_off, size: 64, color: Colors.grey),
              SizedBox(height: 20),
              Text("No employee found"),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: _loadProfile,
                child: Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Profile"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadProfile,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadProfile,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              // Profile Header
              _buildProfileHeader(),
              SizedBox(height: 20),

              // Contact Information
              _buildInfoSection(
                'Contact Information',
                [
                  _buildInfoRow(
                    Icons.email,
                    'Email',
                    _employee!.email,
                    copyable: true,
                  ),
                  _buildInfoRow(
                    Icons.phone,
                    'Mobile',
                    _employee!.mobile,
                    copyable: true,
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Employment Details
              _buildInfoSection(
                'Employment Details',
                [
                  _buildInfoRow(
                    Icons.badge,
                    'Employee ID',
                    _employee!.id.toString(),
                  ),
                  _buildInfoRow(
                    Icons.business_center,
                    'Department',
                    _employee!.department,
                  ),
                  if (_employee!.role.isNotEmpty && _employee!.role != 'Employee')
                    _buildInfoRow(
                      Icons.work,
                      'Role',
                      _employee!.role,
                    ),
                  _buildInfoRow(
                    Icons.calendar_today,
                    'Date of Joining',
                    _employee!.formattedDoj,
                  ),
                  _buildInfoRow(
                    Icons.cake,
                    'Date of Birth',
                    _employee!.formattedDob,
                  ),
                  _buildInfoRow(
                    Icons.payments,
                    'Base Salary',
                    _employee!.formattedSalary,
                  ),
                ],
              ),
              SizedBox(height: 16),

              // Financial Information
              if (_employee!.aadhar.isNotEmpty || 
                  _employee!.pan.isNotEmpty || 
                  _employee!.accountNo > 0)
                _buildInfoSection(
                  'Financial Information',
                  [
                    if (_employee!.pan.isNotEmpty)
                      _buildInfoRow(
                        Icons.credit_card,
                        'PAN',
                        _employee!.pan.toUpperCase(),
                        copyable: true,
                      ),
                    if (_employee!.aadhar.isNotEmpty)
                      _buildInfoRow(
                        Icons.fingerprint,
                        'Aadhar',
                        _employee!.aadhar,
                        copyable: true,
                      ),
                    if (_employee!.accountNo > 0) ...[
                      _buildInfoRow(
                        Icons.account_balance,
                        'Account Number',
                        _employee!.accountNo.toString(),
                        copyable: true,
                      ),
                      if (_employee!.ifsc.isNotEmpty)
                        _buildInfoRow(
                          Icons.qr_code,
                          'IFSC Code',
                          _employee!.ifsc.toUpperCase(),
                          copyable: true,
                        ),
                    ],
                  ],
                ),
              SizedBox(height: 16),

              // Logout Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _logout,
                  icon: Icon(Icons.logout),
                  label: Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}