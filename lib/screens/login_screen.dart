import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../styles/colors.dart';
import '../styles/text_styles.dart';
import 'dashboard.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;

  void _login() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || !email.contains("@")) {
      _showError("Please enter a valid email");
      return;
    }
    if (password.isEmpty) {
      _showError("Please enter your password");
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await ApiService.instance.login(email, password);

      // ✅ You can store token or employee info from res if needed
      // Example: res['token'], res['employee']

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => DashboardScreen(
            employeeEmail: email, // ✅ pass email here
          ),
        ),
      );
    } catch (e) {
      _showError("Login failed: $e");
    }

    setState(() => _loading = false);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: AppTextStyles.bodyMedium),
        backgroundColor: AppColors.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Login', style: AppTextStyles.heading)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _emailController,
              decoration: InputDecoration(
                labelText: "Email Address",
                labelStyle: AppTextStyles.subtitle,
              ),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              decoration: InputDecoration(
                labelText: "Password",
                labelStyle: AppTextStyles.subtitle,
              ),
              obscureText: true,
            ),
            const SizedBox(height: 32),
            _loading
                ? const CircularProgressIndicator()
                : ElevatedButton(
                    onPressed: _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 63, 100, 181),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: AppTextStyles.button,
                    ),
                    child: Text(
                      "Login",
                      style: AppTextStyles.button.copyWith(color: Colors.white),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
