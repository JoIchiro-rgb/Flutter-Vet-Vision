import 'package:cloud_firestore/cloud_firestore.dart';

class MedicalRecordModel {
  final String recordId;
  final String branchId;
  final String petId;
  final String staffId;
  final String? serviceId;
  final String diagnosis;
  final String treatment;
  final String? prescription;
  final String? remarks;
  final DateTime visitDate;

  MedicalRecordModel({
    required this.recordId,
    required this.branchId,
    required this.petId,
    required this.staffId,
    this.serviceId,
    required this.diagnosis,
    required this.treatment,
    this.prescription,
    this.remarks,
    required this.visitDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'recordId': recordId,
      'branchId': branchId,
      'petId': petId,
      'staffId': staffId,
      'serviceId': serviceId,
      'diagnosis': diagnosis,
      'treatment': treatment,
      'prescription': prescription,
      'remarks': remarks,
      'visitDate': visitDate.toIso8601String(),
    };
  }

  // ✅ Helper to parse DateTime from either String or Firestore Timestamp
  static DateTime _parseDateTime(dynamic value) {
    if (value == null) throw Exception('visitDate is null');
    if (value is Timestamp) return value.toDate(); // ✅ Handle Timestamp
    if (value is String) return DateTime.parse(value);
    throw Exception('visitDate has unknown type: ${value.runtimeType}');
  }

  factory MedicalRecordModel.fromMap(String id, Map<String, dynamic> map) {
    return MedicalRecordModel(
      recordId: id,
      branchId: map['branchId'] ?? '',
      petId: map['petId'] ?? '',
      staffId: map['staffId'] ?? '',
      serviceId: map['serviceId'],
      diagnosis: map['diagnosis'] ?? '',
      treatment: map['treatment'] ?? '',
      prescription: map['prescription'],
      remarks: map['remarks'],
      visitDate: _parseDateTime(map['visitDate']),
    );
  }
}
