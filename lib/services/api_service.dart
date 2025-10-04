// lib/services/api_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/time_utils.dart';

class ApiService {
  ApiService._private();
  static final ApiService instance = ApiService._private();

  final String baseUrl =
      'https://hrms-app-deploy-production.up.railway.app/v1/emp';

  // Store both access and refresh tokens
  String? _accessToken;
  String? _refreshToken;

  // Callback for when session expires (navigate to login)
  Function()? onSessionExpired;

  // -------------------------------------------------
  // AUTH METHODS
  // -------------------------------------------------

  /// Login employee with email + password
  /// Endpoint: POST /v1/emp/login
  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse('$baseUrl/login');
    final requestBody = {"email": email, "password": password};
    
    print("\n========== LOGIN REQUEST ==========");
    print("URL: $url");
    print("Headers: Content-Type: application/json");
    print("Body: ${jsonEncode(requestBody)}");
    print("Email: $email");
    print("Password: $password");
    print("===================================\n");
    
    try {
      final res = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(requestBody),
      ).timeout(
        Duration(seconds: 30),
        onTimeout: () {
          print("Request timed out after 30 seconds");
          throw Exception("Request timed out");
        },
      );

      print("\n========== LOGIN RESPONSE ==========");
      print("Status Code: ${res.statusCode}");
      print("Response Headers: ${res.headers}");
      print("Response Body: ${res.body}");
      print("====================================\n");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        // Store BOTH tokens
        _accessToken = data['accessToken'];
        _refreshToken = data['refreshToken'];
        print("Login successful! Tokens stored.");
        print("Access Token: ${_accessToken?.substring(0, 20)}...");
        print("Refresh Token: ${_refreshToken?.substring(0, 20)}...");
        return data;
      } else {
        print("Login failed with status ${res.statusCode}");
        throw Exception("Login failed (${res.statusCode}): ${res.body}");
      }
    } catch (e) {
      print("\nLOGIN ERROR: $e");
      rethrow;
    }
  }

  /// Refresh access token using refresh token
  /// Endpoint: POST /v1/emp/refresh
  /// Refresh access token using refresh token
  Future<Map<String, dynamic>> refreshToken() async {
    if (_refreshToken == null) {
      throw Exception("No refresh token available");
    }

    final url = Uri.parse('$baseUrl/refresh');
    
    print("\n========== REFRESH TOKEN REQUEST ==========");
    print("URL: $url");
    print("Refresh Token (first 50 chars): ${_refreshToken!.substring(0, 50)}...");
    print("Full Authorization Header: Bearer ${_refreshToken!.substring(0, 50)}...");
    print("==========================================\n");

    final res = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $_refreshToken",
      },
      body: jsonEncode({}),
    );

    print("\n========== REFRESH TOKEN RESPONSE ==========");
    print("Status: ${res.statusCode}");
    print("Headers: ${res.headers}");
    print("Body: ${res.body}");
    print("===========================================\n");

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      _accessToken = data['accessToken'];
      
      // Update refresh token if backend sends a new one
      if (data.containsKey('refreshToken')) {
        _refreshToken = data['refreshToken'];
        print("✅ New refresh token received and stored");
      }
      
      print("✅ Token refreshed successfully!");
      return data;
    } else {
      print("❌ Refresh failed - Status: ${res.statusCode}, Body: ${res.body}");
      throw Exception("Token refresh failed (${res.statusCode}): ${res.body}");
    }
  }

  /// Logout and clear tokens
  void logout() {
    _accessToken = null;
    _refreshToken = null;
    print("Logged out - tokens cleared");
  }

  /// Wrapper to handle 401 errors and auto-refresh tokens
  Future<http.Response> _makeAuthenticatedRequest(
    Future<http.Response> Function() request,
  ) async {
    var response = await request();

    // If 401 and we have a refresh token, try to refresh
    if (response.statusCode == 401 && _refreshToken != null) {
      print("Access token expired (401), attempting refresh...");
      
      try {
        await refreshToken();
        print("Token refreshed successfully, retrying original request");
        
        // Retry the original request with new access token
        response = await request();
        
      } catch (e) {
        print("Token refresh failed: $e");
        // Clear tokens and trigger logout
        logout();
        
        // Call the logout callback to navigate to login screen
        if (onSessionExpired != null) {
          onSessionExpired!();
        }
        
        throw Exception("Session expired. Please login again.");
      }
    } else if (response.statusCode == 401 && _refreshToken == null) {
      // No refresh token available
      print("No refresh token available - logging out");
      logout();
      
      if (onSessionExpired != null) {
        onSessionExpired!();
      }
      
      throw Exception("Session expired. Please login again.");
    }

    return response;
  }

  /// Reset password for employee
  /// Endpoint: POST /v1/emp/password/reset
  Future<Map<String, dynamic>> resetPassword(
      String email, String oldPass, String newPass) async {
    final url = Uri.parse('$baseUrl/password/reset');
    
    final res = await _makeAuthenticatedRequest(() => http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        if (_accessToken != null) "Authorization": "Bearer $_accessToken",
      },
      body: jsonEncode({
        "email": email,
        "oldPassword": oldPass,
        "newPassword": newPass,
      }),
    ));

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception("Reset password failed: ${res.body}");
    }
  }

  // -------------------------------------------------
  // EMPLOYEE METHODS
  // -------------------------------------------------

  /// Get logged-in employee details
  /// Endpoint: GET /v1/emp
  Future<Map<String, dynamic>> getEmployeeDetails(String email) async {
    final url = Uri.parse('$baseUrl?email=$email');
    
    print("\n========== GET EMPLOYEE REQUEST ==========");
    print("URL: $url");
    print("Email param: $email");
    print("Has token: ${_accessToken != null}");
    print("=========================================\n");
    
    try {
      final res = await _makeAuthenticatedRequest(() => http.get(
        url,
        headers: {
          "Content-Type": "application/json",
          if (_accessToken != null) "Authorization": "Bearer $_accessToken",
        },
      ).timeout(
        Duration(seconds: 30),
        onTimeout: () {
          print("Employee details request timed out");
          throw Exception("Request timed out");
        },
      ));

      print("\n========== GET EMPLOYEE RESPONSE ==========");
      print("Status: ${res.statusCode}");
      print("Body: ${res.body}");
      print("==========================================\n");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        
        // Check if response is empty or invalid
        if (data == null || (data is Map && data.isEmpty)) {
          throw Exception("Employee not found");
        }
        
        return data;
      } else {
        throw Exception("Failed to fetch employee details (${res.statusCode}): ${res.body}");
      }
    } catch (e) {
      print("Get employee details error: $e");
      rethrow;
    }
  }

  // -------------------------------------------------
  // ATTENDANCE METHODS
  // -------------------------------------------------

  /// Get attendance records
  /// Endpoint: GET /v1/emp/attendence
  Future<dynamic> getAttendance(String employeeEmail) async {
    final url = Uri.parse('$baseUrl/attendence?email=$employeeEmail');
    
    final res = await _makeAuthenticatedRequest(() => http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        if (_accessToken != null) "Authorization": "Bearer $_accessToken",
      },
    ));

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else if (res.statusCode == 404) {
      return null;
    } else {
      throw Exception("Failed to fetch attendance: ${res.body}");
    }
  }

  /// Get Today's Attendance for employee
  Future<Map<String, dynamic>?> getTodayAttendance(String employeeEmail) async {
    try {
      final data = await getAttendance(employeeEmail);
      
      if (data == null) return null;
      
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      // If it's a list, find today's record
      if (data is List) {
        for (var record in data) {
          if (record['details']?['attendanceDate'] == today) {
            return Map<String, dynamic>.from(record);
          }
        }
        return null;
      }
      
      // If it's a single record, check if it's today
      if (data is Map) {
        final attendanceDate = data['details']?['attendanceDate'];
        if (attendanceDate == today) {
          return Map<String, dynamic>.from(data);
        }
      }
      
      return null;
    } catch (e) {
      print("Error getting today's attendance: $e");
      return null;
    }
  }

  /// Employee Check-In
  /// Endpoint: POST /v1/emp/checkin
  Future<Map<String, dynamic>> checkIn({
    required String employeeEmail,
    required DateTime attendanceDate,
  }) async {
    final url = Uri.parse('$baseUrl/checkin');
    
    final body = {
      "details": {
        "employeeEmail": employeeEmail,
        "attendanceDate": TimeUtils.getCurrentDateForAPI(), // Use UTC
      },
      "checkIn": TimeUtils.getCurrentTimeForAPI(), // Use UTC
      "checkOut": null,
      "attendanceStatus": "CHECK_IN_APPROVAL_REQUESTED",
      "otHours": 0.0,
    };

    print("\n========== CHECK-IN REQUEST ==========");
    print("URL: $url");
    print("Body: ${jsonEncode(body)}");
    print("======================================\n");

    final res = await _makeAuthenticatedRequest(() => http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        if (_accessToken != null) "Authorization": "Bearer $_accessToken",
      },
      body: jsonEncode(body),
    ));

    print("\n========== CHECK-IN RESPONSE ==========");
    print("Status: ${res.statusCode}");
    print("Body: ${res.body}");
    print("=======================================\n");

    if (res.statusCode == 200 || res.statusCode == 201) {
      return jsonDecode(res.body);
    }
    
    throw Exception("Check-in failed: ${res.body}");
  }

  /// Employee Check-Out
  /// Endpoint: POST /v1/emp/checkout
  Future<Map<String, dynamic>> checkOut({
    required String employeeEmail,
    required DateTime attendanceDate,
  }) async {
    final url = Uri.parse('$baseUrl/checkout');
    
    final body = {
      "details": {
        "employeeEmail": employeeEmail,
        "attendanceDate": TimeUtils.getCurrentDateForAPI(),
      },
      "checkIn": null,
      "checkOut": TimeUtils.getCurrentTimeForAPI(), // Use UTC
      "attendanceStatus": "CHECK_OUT_APPROVAL_REQUESTED",
      "otHours": 0.0,
    };

    print("\n========== CHECK-OUT REQUEST ==========");
    print("URL: $url");
    print("Body: ${jsonEncode(body)}");
    print("=======================================\n");

    final res = await _makeAuthenticatedRequest(() => http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        if (_accessToken != null) "Authorization": "Bearer $_accessToken",
      },
      body: jsonEncode(body),
    ));

    print("\n========== CHECK-OUT RESPONSE ==========");
    print("Status: ${res.statusCode}");
    print("Body: ${res.body}");
    print("========================================\n");

    if (res.statusCode == 200 || res.statusCode == 201) {
      return jsonDecode(res.body);
    }
    
    throw Exception("Check-out failed: ${res.body}");
  }

  /// Get Attendance History
  Future<List<Map<String, dynamic>>> getAttendanceHistory(String employeeEmail) async {
    try {
      final data = await getAttendance(employeeEmail);
      
      if (data == null) return [];
      
      if (data is List) {
        return data.map((record) => Map<String, dynamic>.from(record)).toList();
      }
      
      if (data is Map) {
        return [Map<String, dynamic>.from(data)];
      }
      
      return [];
    } catch (e) {
      print("Error getting attendance history: $e");
      return [];
    }
  }

  /// Helper: Format DateTime to backend time format (HH:MM:SS.nnnnnnnnn)
  String _formatTimeToBackend(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final second = time.second.toString().padLeft(2, '0');
    final millisecond = time.millisecond.toString().padLeft(3, '0');
    return '$hour:$minute:$second.${millisecond}000000';
  }
}