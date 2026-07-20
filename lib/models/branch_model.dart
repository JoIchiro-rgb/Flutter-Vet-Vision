class BranchModel {
  final String branchId;
  final String branchName;
  final List<String> location; // [street, city, province]

  BranchModel({
    required this.branchId,
    required this.branchName,
    required this.location,
  });

  Map<String, dynamic> toMap() {
    return {
      'branchId': branchId,
      'branchName': branchName,
      'location': location,
    };
  }

  factory BranchModel.fromMap(String id, Map<String, dynamic> map) {
    return BranchModel(
      branchId: id,
      branchName: map['branchName'] ?? '',
      location: List<String>.from(map['location'] ?? []),
    );
  }

  // Helper to get full address
  String get fullAddress => location.join(', ');
}
