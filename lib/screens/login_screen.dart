import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import './dashboard.dart';
import '../styles/app_theme.dart';
import '../styles/text_styles.dart';
import '../utils/snackbar_utils.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _loading = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Convert ddmmyyyy format to yyyy-mm-dd format
  /// Example: 15031995 -> 1995-03-15
  String? _convertDOBFormat(String ddmmyyyy) {
    try {
      // Remove any spaces or special characters
      final cleaned = ddmmyyyy.replaceAll(RegExp(r'[^0-9]'), '');
      
      // Check if length is exactly 8 digits
      if (cleaned.length != 8) {
        return null;
      }

      // Extract day, month, year
      final day = cleaned.substring(0, 2);
      final month = cleaned.substring(2, 4);
      final year = cleaned.substring(4, 8);

      // Validate ranges
      final dayInt = int.tryParse(day);
      final monthInt = int.tryParse(month);
      final yearInt = int.tryParse(year);

      if (dayInt == null || monthInt == null || yearInt == null) {
        return null;
      }

      if (dayInt < 1 || dayInt > 31) {
        return null;
      }

      if (monthInt < 1 || monthInt > 12) {
        return null;
      }

      if (yearInt < 1900 || yearInt > DateTime.now().year) {
        return null;
      }

      // Try to create a DateTime to validate the date
      try {
        DateTime(yearInt, monthInt, dayInt);
      } catch (e) {
        return null; // Invalid date (e.g., 31st Feb)
      }

      // Return in yyyy-mm-dd format
      return '$year-$month-$day';
    } catch (e) {
      return null;
    }
  }

  /// Validate DOB format (ddmmyyyy)
  String? _validateDOB(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your date of birth';
    }

    final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');

    if (cleaned.length != 8) {
      return 'DOB must be 8 digits (ddmmyyyy)';
    }

    final converted = _convertDOBFormat(cleaned);
    if (converted == null) {
      return 'Invalid date. Use ddmmyyyy format (e.g., 15031995)';
    }

    return null;
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _loading = true);

    try {
      final email = _emailController.text.trim();
      final dobInput = _passwordController.text.trim();

      // Convert DOB format
      final convertedDOB = _convertDOBFormat(dobInput);
      
      if (convertedDOB == null) {
        SnackbarUtils.showError(
          context,
          'Invalid date format. Please use ddmmyyyy (e.g., 15031995)',
        );
        setState(() => _loading = false);
        return;
      }

      print("Login attempt:");
      print("Email: $email");
      print("DOB Input (ddmmyyyy): $dobInput");
      print("DOB Converted (yyyy-mm-dd): $convertedDOB");

      // Call login API with converted DOB
      final response = await ApiService.instance.login(email, convertedDOB);

      print("Login successful!");
      print("Response: $response");

      if (mounted) {
        // Setup session expired callback
        ApiService.instance.onSessionExpired = () {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
          SnackbarUtils.showError(
            context,
            'Session expired. Please login again.',
          );
        };

        // Navigate to Dashboard
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => DashboardScreen(employeeEmail: email),
          ),
        );

        SnackbarUtils.showSuccess(context, 'Welcome back!');
      }
    } catch (e) {
      print("Login error: $e");
      
      if (mounted) {
        String errorMessage = 'Login failed. Please check your credentials.';
        
        if (e.toString().contains('401') || e.toString().contains('Login failed')) {
          errorMessage = 'Invalid email or date of birth. Please try again.';
        } else if (e.toString().contains('timeout')) {
          errorMessage = 'Connection timeout. Please check your internet.';
        } else if (e.toString().contains('SocketException')) {
          errorMessage = 'No internet connection. Please try again.';
        }

        SnackbarUtils.showError(context, errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Logo/Icon
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                    ),
                    child: Icon(
                      Icons.business_center,
                      size: 60,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // App Title
                  Text(
                    "Orvexa Login",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  
                  Text(
                    "Welcome back! Please login to continue",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 40),

                  // Email Field
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'your.email@company.com',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!value.contains('@')) {
                        return 'Please enter a valid email';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),

                  // Password/DOB Field
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Date of Birth (Password)',
                      hintText: 'ddmmyyyy (e.g., 15031995)',
                      prefixIcon: Icon(Icons.cake_outlined),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                      helperText: 'Format: ddmmyyyy (Day Month Year)',
                      helperStyle: TextStyle(fontSize: 12),
                    ),
                    validator: _validateDOB,
                    onFieldSubmitted: (_) => _handleLogin(),
                  ),
                  const SizedBox(height: 12),

                  // Format Help Card
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Enter your DOB as password in ddmmyyyy format\nExample: 15th March 1995 = 15031995',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[900],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Login Button
                  SizedBox(
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _loading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryGreen,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: _loading
                          ? SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : Text(
                              'Login',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Additional Info
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'First time login?',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Your password is your date of birth',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}