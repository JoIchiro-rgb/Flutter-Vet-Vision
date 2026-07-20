import 'package:cloud_firestore/cloud_firestore.dart';

class SaleModel {
  final String saleId;
  final String branchId;
  final String staffId;
  final String? customerId;
  final double totalAmount;
  final String paymentMethod;
  final DateTime saleDate;
  final List<SaleItemModel>? items;

  SaleModel({
    required this.saleId,
    required this.branchId,
    required this.staffId,
    this.customerId,
    required this.totalAmount,
    required this.paymentMethod,
    required this.saleDate,
    this.items,
  });

  Map<String, dynamic> toMap() {
    return {
      'saleId': saleId,
      'branchId': branchId,
      'staffId': staffId,
      'customerId': customerId,
      'totalAmount': totalAmount,
      'paymentMethod': paymentMethod,
      'saleDate': saleDate.toIso8601String(),
    };
  }

  // ✅ Helper to parse DateTime from either String or Firestore Timestamp
  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate(); // ✅ Handle Timestamp
    if (value is String) return DateTime.parse(value);
    return DateTime.now();
  }

  factory SaleModel.fromMap(String id, Map<String, dynamic> map) {
    return SaleModel(
      saleId: id,
      branchId: map['branchId'] ?? '',
      staffId: map['staffId'] ?? '',
      customerId: map['customerId'],
      totalAmount: (map['totalAmount'] ?? 0).toDouble(),
      paymentMethod: map['paymentMethod'] ?? 'Cash',
      saleDate: _parseDateTime(map['saleDate']), // ✅ Use the helper
    );
  }
}

class SaleItemModel {
  final String saleItemId;
  final String productId;
  final String? serviceId;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double subtotal;

  SaleItemModel({
    required this.saleItemId,
    required this.productId,
    this.serviceId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  Map<String, dynamic> toMap() {
    return {
      'saleItemId': saleItemId,
      'productId': productId,
      'serviceId': serviceId,
      'itemName': itemName,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'subtotal': subtotal,
    };
  }

  factory SaleItemModel.fromMap(String id, Map<String, dynamic> map) {
    return SaleItemModel(
      saleItemId: id,
      productId: map['productId'] ?? '',
      serviceId: map['serviceId'],
      itemName: map['itemName'] ?? '',
      quantity: (map['quantity'] ?? 0).toInt(),
      unitPrice: (map['unitPrice'] ?? 0).toDouble(),
      subtotal: (map['subtotal'] ?? 0).toDouble(),
    );
  }
}
