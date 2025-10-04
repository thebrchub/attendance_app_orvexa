import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard.dart';
import 'screens/history_screen.dart';
import 'screens/profile_screen.dart';
import 'styles/app_theme.dart';
import 'services/api_service.dart';

// Global navigator key to allow navigation from anywhere
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set up session expired callback
  ApiService.instance.onSessionExpired = () {
    // Navigate to login screen and clear all previous routes
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
    
    // Optional: Show a snackbar message
    navigatorKey.currentState?.overlay?.context.let((context) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session expired. Please login again.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 3),
        ),
      );
    });
  };
  
  runApp(const AttendanceApp());
}

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attendance MVP',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorKey: navigatorKey, // Add this line
      home: const LoginScreen(),
    );
  }
}

// Extension helper for context access
extension on BuildContext? {
  void let(void Function(BuildContext) fn) {
    if (this != null) fn(this!);
  }
}