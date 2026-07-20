import 'package:flutter/material.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/inventory_model.dart';
import 'package:vet_vision/models/product_model.dart';
import 'package:vet_vision/util/constant.dart';

class StaffInventory extends StatefulWidget {
  final String branchId;

  const StaffInventory({super.key, required this.branchId}); // ✅ Add branchId

  @override
  State<StaffInventory> createState() => _StaffInventoryState();
}

class _StaffInventoryState extends State<StaffInventory> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  List<Map<String, dynamic>> _products = [];
  int _totalItems = 0;
  int _lowStock = 0;
  int _outOfStock = 0;
  String _branchName = '';

  @override
  void initState() {
    super.initState();
    _branchName = widget.branchId == 'BR001' ? 'Ibaan' : 'San Jose';
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final branchId = widget.branchId;

      final invSnapshot = await _firestore.inventory
          .where('branchId', isEqualTo: branchId)
          .get();
      final productSnapshot = await _firestore.products.get();

      List<Map<String, dynamic>> temp = [];
      int total = 0;
      int low = 0;
      int out = 0;

      for (var doc in invSnapshot.docs) {
        final inv = InventoryModel.fromMap(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
        total += inv.quantity;
        if (inv.quantity == 0) out++;
        if (inv.quantity < 20 && inv.quantity > 0) low++;

        final productDoc = productSnapshot.docs.firstWhere(
          (p) => p.id == inv.productId,
          orElse: () => throw Exception('Product not found'),
        );
        final prod = ProductModel.fromMap(
          productDoc.id,
          productDoc.data() as Map<String, dynamic>,
        );

        temp.add({
          'product': prod.productName,
          'stock': inv.quantity,
          'reorder': 20,
          'movement': inv.quantity > 30
              ? 'Fast'
              : (inv.quantity > 0 ? 'Slow' : 'Out'),
          'status': inv.quantity == 0
              ? 'Out of stock'
              : (inv.quantity < 20 ? 'Low stock' : 'Ok'),
        });
      }

      setState(() {
        _products = temp;
        _totalItems = total;
        _lowStock = low;
        _outOfStock = out;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      print('Error loading inventory: $e');
    }
  }

  Future<void> _requestStock(String productName) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Stock request sent for $productName')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Branch - $_branchName',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'You are viewing inventory for $_branchName branch only.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      _SummaryCard('Total items', '$_totalItems', AppColors.primary),
                      const SizedBox(width: 12),
                      _SummaryCard(
                        'Low stock items',
                        '$_lowStock',
                        AppColors.warning,
                      ),
                      const SizedBox(width: 12),
                      _SummaryCard('Out of stock', '$_outOfStock', AppColors.danger),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Card(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Product')),
                          DataColumn(label: Text('Stock')),
                          DataColumn(label: Text('Reorder pt.')),
                          DataColumn(label: Text('Movement')),
                          DataColumn(label: Text('Status')),
                          DataColumn(label: Text('Action')),
                        ],
                        rows: _products.map((item) {
                          final isLow =
                              item['status'] == 'Low stock' ||
                              item['status'] == 'Out of stock';
                          return DataRow(
                            cells: [
                              DataCell(Text(item['product'])),
                              DataCell(Text('${item['stock']} pcs')),
                              DataCell(Text('${item['reorder']} pcs')),
                              DataCell(Text(item['movement'])),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: item['status'] == 'Ok'
                                        ? AppColors.successBg
                                        : (item['status'] == 'Low stock'
                                              ? AppColors.warningBg
                                              : AppColors.dangerBg),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item['status'],
                                    style: TextStyle(
                                      color: item['status'] == 'Ok'
                                          ? AppColors.success
                                          : (item['status'] == 'Low stock'
                                                ? AppColors.warning
                                                : AppColors.danger),
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(
                                isLow
                                    ? ElevatedButton(
                                        onPressed: () =>
                                            _requestStock(item['product']),
                                        child: const Text('Request Stock'),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SummaryCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
