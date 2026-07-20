class ProductModel {
  final String productId;
  final String productName;
  final String category; // e.g., 'Food', 'Medicine', 'Accessory'
  final String? description;
  final double unitPrice;

  ProductModel({
    required this.productId,
    required this.productName,
    required this.category,
    this.description,
    required this.unitPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'category': category,
      'description': description,
      'unitPrice': unitPrice,
    };
  }

  factory ProductModel.fromMap(String id, Map<String, dynamic> map) {
    return ProductModel(
      productId: id,
      productName: map['productName'] ?? '',
      category: map['category'] ?? '',
      description: map['description'],
      unitPrice: (map['unitPrice'] ?? 0).toDouble(),
    );
  }
}
