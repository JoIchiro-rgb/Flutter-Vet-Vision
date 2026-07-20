import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryModel {
  final String inventoryId;
  final String productId;
  final String branchId;
  final int quantity;
  final DateTime lastUpdated;

  InventoryModel({
    required this.inventoryId,
    required this.productId,
    required this.branchId,
    required this.quantity,
    required this.lastUpdated,
  });

  Map<String, dynamic> toMap() {
    return {
      'inventoryId': inventoryId,
      'productId': productId,
      'branchId': branchId,
      'quantity': quantity,
      'lastUpdated': lastUpdated.toIso8601String(),
    };
  }

  static DateTime _parseDateTimeRequired(dynamic value) {
    if (value == null) throw Exception('Missing required date');
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.parse(value);
    throw Exception('Invalid date type');
  }

  factory InventoryModel.fromMap(String id, Map<String, dynamic> map) {
    return InventoryModel(
      inventoryId: id,
      productId: map['productId'] ?? '',
      branchId: map['branchId'] ?? '',
      quantity: (map['quantity'] ?? 0).toInt(),
      lastUpdated: _parseDateTimeRequired(map['lastUpdated']),
    );
  }
}
