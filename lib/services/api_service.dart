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
  Future<Map<String, dynamic>> refreshToken() async {
    if (_refreshToken == null) {
      throw Exception("No refresh token available");
    }

    final url = Uri.parse('$baseUrl/refresh');
    
    // Remove "Bearer " prefix if it exists in the stored refresh token
    String cleanRefreshToken = _refreshToken!;
    if (cleanRefreshToken.startsWith('Bearer ')) {
      cleanRefreshToken = cleanRefreshToken.substring(7);
    }
    
    print("\n========== REFRESH TOKEN REQUEST ==========");
    print("URL: $url");
    print("Refresh Token (first 50 chars): ${cleanRefreshToken.substring(0, 50)}...");
    print("Full Authorization Header: Bearer ${cleanRefreshToken.substring(0, 50)}...");
    print("==========================================\n");

    final res = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $cleanRefreshToken",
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
      // Store it AS-IS (even if it has "Bearer" prefix)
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
  /// Note: According to OpenAPI spec, this endpoint doesn't require query parameters
  /// It uses the authenticated user's token to identify the employee
  Future<Map<String, dynamic>> getEmployeeDetails() async {
    final url = Uri.parse(baseUrl);
    
    print("\n========== GET EMPLOYEE REQUEST ==========");
    print("URL: $url");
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

  /// Get attendance records for logged-in employee
  /// Endpoint: GET /v1/emp/attendence
  /// Note: According to OpenAPI spec, this returns the authenticated employee's attendance
  /// Returns a single Attendance object, not an array
  Future<Map<String, dynamic>?> getAttendance() async {
    final url = Uri.parse('$baseUrl/attendence');
    
    print("\n========== GET ATTENDANCE REQUEST ==========");
    print("URL: $url");
    print("Has token: ${_accessToken != null}");
    print("===========================================\n");
    
    try {
      final res = await _makeAuthenticatedRequest(() => http.get(
        url,
        headers: {
          "Content-Type": "application/json",
          if (_accessToken != null) "Authorization": "Bearer $_accessToken",
        },
      ));

      print("\n========== GET ATTENDANCE RESPONSE ==========");
      print("Status: ${res.statusCode}");
      print("Body: ${res.body}");
      print("============================================\n");

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data is Map ? Map<String, dynamic>.from(data) : null;
      } else if (res.statusCode == 404) {
        return null;
      } else {
        throw Exception("Failed to fetch attendance: ${res.body}");
      }
    } catch (e) {
      print("Get attendance error: $e");
      return null;
    }
  }

  /// Get Today's Attendance for logged-in employee
  Future<Map<String, dynamic>?> getTodayAttendance() async {
    try {
      final data = await getAttendance();
      
      if (data == null) return null;
      
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      
      // Check if the attendance record is for today
      final attendanceDate = data['details']?['attendanceDate'];
      if (attendanceDate == today) {
        return data;
      }
      
      return null;
    } catch (e) {
      print("Error getting today's attendance: $e");
      return null;
    }
  }

  /// Employee Check-In
  /// Endpoint: POST /v1/emp/checkin
  /// Note: According to OpenAPI spec, the request body should be an Attendance object
  Future<Map<String, dynamic>> checkIn() async {
    final url = Uri.parse('$baseUrl/checkin');
    
    // ✅ SIMPLIFIED: Let backend determine the status
    // Don't send attendanceStatus in the request
    final body = {
      "details": {
        "attendanceDate": TimeUtils.getCurrentDateForAPI(),
      },
      "checkIn": TimeUtils.getCurrentTimeForAPI(),
      // Removed: "attendanceStatus" - let backend decide
      // Removed: "checkOut" - not needed for check-in
      // Removed: "otHours" - backend will calculate
    };

    print("\n========== CHECK-IN REQUEST ==========");
    print("URL: $url");
    print("Body: ${jsonEncode(body)}");
    print("Current Time: ${TimeUtils.getCurrentTimeForAPI()}");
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
      final response = jsonDecode(res.body);
      
      // Log the status returned by backend
      final status = response['attendanceStatus'];
      print("✅ Check-in successful! Status: $status");
      
      if (status == 'CHECK_IN_APPROVAL_REQUESTED') {
        print("⏳ Check-in requires HR approval (possibly late)");
      } else if (status == 'CHECKED_IN') {
        print("✅ Check-in auto-approved (on time)");
      }
      
      return response;
    }
    
    // Parse and throw ONLY the clean error message
    final errorMsg = _parseErrorMessage(res.body, "Check-in failed");
    print("❌ Check-in failed: '$errorMsg'");
    throw Exception(errorMsg);
  }


  /// Employee Check-Out
  /// Endpoint: POST /v1/emp/checkout
  /// Note: According to OpenAPI spec, the request body should be an Attendance object
  Future<Map<String, dynamic>> checkOut() async {
    final url = Uri.parse('$baseUrl/checkout');
    
    // ✅ SIMPLIFIED: Let backend determine the status
    final body = {
      "details": {
        "attendanceDate": TimeUtils.getCurrentDateForAPI(),
      },
      "checkOut": TimeUtils.getCurrentTimeForAPI(),
      // Removed: "attendanceStatus" - let backend decide
      // Removed: "checkIn" - backend already has this
      // Removed: "otHours" - backend will calculate
    };

    print("\n========== CHECK-OUT REQUEST ==========");
    print("URL: $url");
    print("Body: ${jsonEncode(body)}");
    print("Current Time: ${TimeUtils.getCurrentTimeForAPI()}");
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
      final response = jsonDecode(res.body);
      
      // Log the status returned by backend
      final status = response['attendanceStatus'];
      print("✅ Check-out successful! Status: $status");
      
      if (status == 'CHECK_OUT_APPROVAL_REQUESTED') {
        print("⏳ Check-out requires HR approval");
      } else if (status == 'CHECKED_OUT') {
        print("✅ Check-out auto-approved");
      }
      
      return response;
    }
    
    // Parse and throw ONLY the clean error message
    final errorMsg = _parseErrorMessage(res.body, "Check-out failed");
    print("❌ Check-out failed: '$errorMsg'");
    throw Exception(errorMsg);
  }

  /// Parse error message from backend response
  /// Extracts the actual error message from the JSON response
  String _parseErrorMessage(String responseBody, String defaultMessage) {
    try {
      final json = jsonDecode(responseBody);
      
      // Check for "details" array with error messages (priority 1)
      if (json['details'] is List && (json['details'] as List).isNotEmpty) {
        final details = json['details'] as List;
        final message = details.join(', ');
        print("📋 Found details array: $message");
        return message;
      }
      
      // Check for "message" field (priority 2)
      if (json['message'] != null && json['message'].toString().isNotEmpty) {
        final message = json['message'].toString();
        print("📋 Found message field: $message");
        // Don't return generic "Validation failed" messages, look for details
        if (message != "Validation failed") {
          return message;
        }
      }
      
      // Return default message if we can't parse
      print("⚠️ Couldn't parse error, using default");
      return defaultMessage;
    } catch (e) {
      print("❌ Error parsing error message: $e");
      return defaultMessage;
    }
  }

  /// Get Attendance History
  /// Note: Since the API returns a single attendance object (current day),
  /// this method maintains compatibility with existing code by returning a list
  Future<List<Map<String, dynamic>>> getAttendanceHistory() async {
    try {
      final data = await getAttendance();
      
      if (data == null) return [];
      
      return [data];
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