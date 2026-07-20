import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String userId;
  final String? branchId;
  final String firstName;
  final String lastName;
  final String username;
  final String email;
  final String? password;
  final String? gender;
  final String? contactNumber;
  final DateTime? birthday;
  final String role;
  final String status;
  final DateTime createdAt;

  UserModel({
    required this.userId,
    this.branchId,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.email,
    this.password,
    this.gender,
    this.contactNumber,
    this.birthday,
    required this.role,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'branchId': branchId,
      'firstName': firstName,
      'lastName': lastName,
      'username': username,
      'email': email,
      'password': password,
      'gender': gender,
      'contactNumber': contactNumber,
      'birthday': birthday?.toIso8601String(),
      'role': role,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  // ✅ copyWith method - INSIDE the class
  UserModel copyWith({
    String? userId,
    String? branchId,
    String? firstName,
    String? lastName,
    String? username,
    String? email,
    String? password,
    String? gender,
    String? contactNumber,
    DateTime? birthday,
    String? role,
    String? status,
    DateTime? createdAt,
  }) {
    return UserModel(
      userId: userId ?? this.userId,
      branchId: branchId ?? this.branchId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      email: email ?? this.email,
      password: password ?? this.password,
      gender: gender ?? this.gender,
      contactNumber: contactNumber ?? this.contactNumber,
      birthday: birthday ?? this.birthday,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.parse(value);
    return null;
  }

  static DateTime _parseDateTimeRequired(dynamic value) {
    if (value == null) throw Exception('Missing required date');
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.parse(value);
    throw Exception('Invalid date type');
  }

  factory UserModel.fromMap(String id, Map<String, dynamic> map) {
    return UserModel(
      userId: id,
      branchId: map['branchId'] as String?,
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      username: map['username'] ?? '',
      email: map['email'] ?? '',
      password: map['password'] as String?,
      gender: map['gender'] as String?,
      contactNumber: map['contactNumber']?.toString(),
      birthday: _parseDateTime(map['birthday']),
      role: map['role'] ?? 'customer',
      status: map['status'] ?? 'active',
      createdAt: _parseDateTimeRequired(map['createdAt']),
    );
  }
}
