class ServiceModel {
  final String serviceId;
  final String serviceName;
  final String? description;
  final double price;

  ServiceModel({
    required this.serviceId,
    required this.serviceName,
    this.description,
    required this.price,
  });

  Map<String, dynamic> toMap() {
    return {
      'serviceId': serviceId,
      'serviceName': serviceName,
      'description': description,
      'price': price,
    };
  }

  factory ServiceModel.fromMap(String id, Map<String, dynamic> map) {
    return ServiceModel(
      serviceId: id,
      serviceName: map['serviceName'] ?? '',
      description: map['description'],
      price: (map['price'] ?? 0).toDouble(),
    );
  }
}
