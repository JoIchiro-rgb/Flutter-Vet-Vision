import 'package:cloud_firestore/cloud_firestore.dart'; // ✅ for Timestamp

class PetModel {
  final String petId;
  final String ownerId;
  final String petName;
  final String species;
  final String breed;
  final DateTime? birthDate;
  final double weight;

  PetModel({
    required this.petId,
    required this.ownerId,
    required this.petName,
    required this.species,
    required this.breed,
    this.birthDate,
    required this.weight,
  });

  Map<String, dynamic> toMap() {
    return {
      'petId': petId,
      'ownerId': ownerId,
      'petName': petName,
      'species': species,
      'breed': breed,
      'birthDate': birthDate?.toIso8601String(),
      'weight(kg)': weight,
    };
  }

  // ✅ Helper to parse DateTime from either String or Firestore Timestamp
  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.parse(value);
    return null;
  }

  factory PetModel.fromMap(String id, Map<String, dynamic> map) {
    // Handle both 'weight' and 'weight(kg)'
    final weightKey = map.containsKey('weight(kg)') ? 'weight(kg)' : 'weight';
    return PetModel(
      petId: id,
      ownerId: map['ownerId'] ?? '',
      petName: map['petName'] ?? '',
      species: map['species'] ?? '',
      breed: map['breed'] ?? '',
      birthDate: _parseDateTime(map['birthDate']), // ✅ now handles Timestamp
      weight: (map[weightKey] ?? 0).toDouble(),
    );
  }
}
