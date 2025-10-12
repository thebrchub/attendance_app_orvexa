// lib/models/employee.dart

class Employee {
  final String email;
  final String mobile;
  final int id;
  final String name;
  final String doj; // Date of Joining (YYYY-MM-DD)
  final String dob; // Date of Birth (YYYY-MM-DD)
  final String department; // Department from API
  final double baseSalary;
  final String aadhar;
  final String pan;
  final int accountNo;
  final String ifsc;
  final String role; // Role/Designation

  Employee({
    required this.email,
    required this.mobile,
    required this.id,
    required this.name,
    required this.doj,
    required this.dob,
    required this.department,
    required this.baseSalary,
    required this.aadhar,
    required this.pan,
    required this.accountNo,
    required this.ifsc,
    this.role = 'Employee',
  });

  /// Parse from backend JSON response
  /// Backend format (from OpenAPI spec):
  /// {
  ///   "email": "string",
  ///   "mobile": "string",
  ///   "id": 0,
  ///   "name": "string",
  ///   "doj": "2022-03-10",
  ///   "dob": "2022-03-10",
  ///   "department": "string",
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
      department: json['department'] as String? ?? 'General',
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
      'department': department,
      'details': {
        'salary': baseSalary,
        'aadhar': aadhar,
        'pan': pan,
        'accountNo': accountNo,
        'ifsc': ifsc,
      },
      if (role != 'Employee') 'role': role,
    };
  }

  /// Get formatted date of joining
  String get formattedDoj {
    if (doj.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(doj);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return doj;
    }
  }

  /// Get formatted date of birth
  String get formattedDob {
    if (dob.isEmpty) return 'N/A';
    try {
      final date = DateTime.parse(dob);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dob;
    }
  }

  /// Get formatted salary
  String get formattedSalary {
    if (baseSalary == 0) return '₹0';
    
    // Format with Indian number system (lakhs, crores)
    if (baseSalary >= 10000000) {
      // Crores
      final crores = baseSalary / 10000000;
      return '₹${crores.toStringAsFixed(2)} Cr';
    } else if (baseSalary >= 100000) {
      // Lakhs
      final lakhs = baseSalary / 100000;
      return '₹${lakhs.toStringAsFixed(2)} L';
    } else if (baseSalary >= 1000) {
      // Thousands
      final thousands = baseSalary / 1000;
      return '₹${thousands.toStringAsFixed(2)} K';
    } else {
      return '₹${baseSalary.toStringAsFixed(2)}';
    }
  }

  /// Get employee initials for avatar
  String get initials {
    if (name.isEmpty) return 'E';
    
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  /// Check if employee details are complete
  bool get isComplete {
    return email.isNotEmpty &&
           mobile.isNotEmpty &&
           name.isNotEmpty &&
           doj.isNotEmpty &&
           dob.isNotEmpty &&
           department.isNotEmpty;
  }

  /// Copy with method for updating fields
  Employee copyWith({
    String? email,
    String? mobile,
    int? id,
    String? name,
    String? doj,
    String? dob,
    String? department,
    double? baseSalary,
    String? aadhar,
    String? pan,
    int? accountNo,
    String? ifsc,
    String? role,
  }) {
    return Employee(
      email: email ?? this.email,
      mobile: mobile ?? this.mobile,
      id: id ?? this.id,
      name: name ?? this.name,
      doj: doj ?? this.doj,
      dob: dob ?? this.dob,
      department: department ?? this.department,
      baseSalary: baseSalary ?? this.baseSalary,
      aadhar: aadhar ?? this.aadhar,
      pan: pan ?? this.pan,
      accountNo: accountNo ?? this.accountNo,
      ifsc: ifsc ?? this.ifsc,
      role: role ?? this.role,
    );
  }

  @override
  String toString() {
    return 'Employee(id: $id, name: $name, email: $email, department: $department)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Employee &&
        other.email == email &&
        other.id == id;
  }

  @override
  int get hashCode => email.hashCode ^ id.hashCode;
}