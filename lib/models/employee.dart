// lib/models/employee.dart

class Employee {
  final String email;
  final String mobile;
  final int id;
  final String name;
  final String doj; // Date of Joining (YYYY-MM-DD)
  final String dob; // Date of Birth (YYYY-MM-DD)
  final double baseSalary;
  final String aadhar;
  final String pan;
  final int accountNo;
  final String ifsc;
  final String role; // Computed from name or set default

  Employee({
    required this.email,
    required this.mobile,
    required this.id,
    required this.name,
    required this.doj,
    required this.dob,
    required this.baseSalary,
    required this.aadhar,
    required this.pan,
    required this.accountNo,
    required this.ifsc,
    this.role = 'Employee',
  });

  /// Parse from backend JSON response
  /// Backend format:
  /// {
  ///   "email": "string",
  ///   "mobile": "string",
  ///   "id": 0,
  ///   "name": "string",
  ///   "doj": "2022-03-10",
  ///   "dob": "2022-03-10",
  ///   "details": {
  ///     "salary": 0,
  ///     "aadhar": "string",
  ///     "pan": "string",
  ///     "accountNo": 0,
  ///     "ifsc": "string"
  ///   }
  /// }
  factory Employee.fromJson(Map<String, dynamic> json) {
    final details = json['details'] as Map<String, dynamic>? ?? {};
    
    // Parse id - could be int or string
    int parsedId = 0;
    if (json['id'] is int) {
      parsedId = json['id'] as int;
    } else if (json['id'] is String) {
      parsedId = int.tryParse(json['id'] as String) ?? 0;
    }
    
    // Parse accountNo - could be int or string
    int parsedAccountNo = 0;
    final accountNoValue = details['accountNo'];
    if (accountNoValue is int) {
      parsedAccountNo = accountNoValue;
    } else if (accountNoValue is String) {
      parsedAccountNo = int.tryParse(accountNoValue) ?? 0;
    }
    
    return Employee(
      email: json['email'] as String? ?? '',
      mobile: json['mobile'] as String? ?? '',
      id: parsedId,
      name: json['name'] as String? ?? 'Unknown',
      doj: json['doj'] as String? ?? '',
      dob: json['dob'] as String? ?? '',
      baseSalary: (details['salary'] as num?)?.toDouble() ?? 0.0,
      aadhar: details['aadhar']?.toString() ?? '',
      pan: details['pan'] as String? ?? '',
      accountNo: parsedAccountNo,
      ifsc: details['ifsc'] as String? ?? '',
      role: json['role'] as String? ?? 'Employee',
    );
  }

  /// Convert to JSON for API requests
  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'mobile': mobile,
      'id': id,
      'name': name,
      'doj': doj,
      'dob': dob,
      'details': {
        'salary': baseSalary,
        'aadhar': aadhar,
        'pan': pan,
        'accountNo': accountNo,
        'ifsc': ifsc,
      },
    };
  }
}