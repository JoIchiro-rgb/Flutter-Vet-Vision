import 'package:flutter/material.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/inventory_model.dart';
import 'package:vet_vision/models/product_model.dart';
import 'package:vet_vision/util/constant.dart';

class InventoryManagement extends StatefulWidget {
  const InventoryManagement({super.key});

  @override
  State<InventoryManagement> createState() => _InventoryManagementState();
}

class _InventoryManagementState extends State<InventoryManagement> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  List<Map<String, dynamic>> _inventoryItems = [];
  List<ProductModel> _products = [];
  int _totalSKUs = 0;
  int _lowStockItems = 0;
  int _fastMovingItems = 0;
  String _searchQuery = '';

  // App Theme Palette Configuration
  static const Color primaryGreen = AppColors.primary;
  static const Color lightGreenBg = AppColors.successBg;
  static const Color accentGreen = AppColors.border;
  static const Color alertRed = AppColors.danger;
  static final Color lightRedBg = AppColors.dangerBg;
  static const Color alertYellow = AppColors.warning;
  static final Color lightYellowBg = AppColors.warningBg;
  static const Color pureWhite = AppColors.cardWhite;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final productSnapshot = await _firestore.product.get();
      print('✅ Products found: ${productSnapshot.docs.length}');

      _products = productSnapshot.docs
          .map(
            (doc) => ProductModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            ),
          )
          .toList();

      final productMap = {for (var p in _products) p.productId: p};

      final inventorySnapshot = await _firestore.inventory.get();
      print('✅ Inventory items found: ${inventorySnapshot.docs.length}');

      _inventoryItems = [];
      int lowStock = 0;
      int fastMoving = 0;

      for (var doc in inventorySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final inv = InventoryModel.fromMap(doc.id, data);

        final product = productMap[inv.productId];

        final productName =
            product?.productName ?? 'Product Not Found (ID: ${inv.productId})';
        final category = product?.category ?? 'Unknown';
        final unitPrice = product?.unitPrice ?? 0;

        final movement = inv.quantity > 30
            ? 'Fast'
            : (inv.quantity > 0 ? 'Slow' : 'Out');
        final status = inv.quantity == 0
            ? 'Out of stock'
            : (inv.quantity < 20 ? 'Low stock' : 'Ok');

        if (status == 'Low stock') lowStock++;
        if (movement == 'Fast') fastMoving++;

        _inventoryItems.add({
          'inventoryId': inv.inventoryId,
          'productId': inv.productId,
          'productName': productName,
          'category': category,
          'unitPrice': unitPrice,
          'stock': inv.quantity,
          'reorderPoint': 20,
          'movement': movement,
          'status': status,
          'lastUpdated': inv.lastUpdated,
        });
      }

      _totalSKUs = _inventoryItems.length;
      _lowStockItems = lowStock;
      _fastMovingItems = fastMoving;

      if (_inventoryItems.isEmpty && _products.isNotEmpty) {
        print('📦 No inventory found, creating sample data from products');
        for (var product in _products) {
          _inventoryItems.add({
            'inventoryId': 'INV_${product.productId}',
            'productId': product.productId,
            'productName': product.productName,
            'category': product.category,
            'unitPrice': product.unitPrice,
            'stock':
                10 +
                (int.tryParse(product.productId.replaceAll('PRD', '')) ?? 0) %
                    30,
            'reorderPoint': 20,
            'movement': 'Slow',
            'status': 'Ok',
            'lastUpdated': DateTime.now(),
          });
        }
        _totalSKUs = _inventoryItems.length;
        _lowStockItems = 0;
        _fastMovingItems = 0;
      }
    } catch (e) {
      print('❌ Error loading inventory: $e');
      _useMockData();
    }
    setState(() => _loading = false);
  }

  void _useMockData() {
    _inventoryItems = [
      {
        'inventoryId': 'INV001',
        'productId': 'PRD001',
        'productName': 'Pet food (dog)',
        'category': 'Food',
        'unitPrice': 3200,
        'stock': 12,
        'reorderPoint': 20,
        'movement': 'Fast',
        'status': 'Low stock',
      },
      {
        'inventoryId': 'INV002',
        'productId': 'PRD002',
        'productName': 'Shampoo (cat)',
        'category': 'Grooming',
        'unitPrice': 420,
        'stock': 45,
        'reorderPoint': 15,
        'movement': 'Fast',
        'status': 'Ok',
      },
      {
        'inventoryId': 'INV003',
        'productId': 'PRD003',
        'productName': 'Vitamins (multi)',
        'category': 'Medicine',
        'unitPrice': 850,
        'stock': 8,
        'reorderPoint': 10,
        'movement': 'Slow',
        'status': 'Low stock',
      },
      {
        'inventoryId': 'INV004',
        'productId': 'PRD004',
        'productName': 'Flea treatment',
        'category': 'Medicine',
        'unitPrice': 980,
        'stock': 30,
        'reorderPoint': 12,
        'movement': 'Slow',
        'status': 'Ok',
      },
    ];
    _totalSKUs = _inventoryItems.length;
    _lowStockItems = 2;
    _fastMovingItems = 2;
  }

  List<Map<String, dynamic>> get _filteredItems {
    if (_searchQuery.isEmpty) return _inventoryItems;
    return _inventoryItems.where((item) {
      final name = (item['productName'] ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query);
    }).toList();
  }

  Future<void> _addInventoryItem() async {
    if (_products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'No products available. Please add products first.',
          ),
          backgroundColor: alertYellow,
        ),
      );
      return;
    }

    String? selectedProductId;
    int quantity = 1;
    final quantityController = TextEditingController(text: '1');

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: pureWhite,
            title: Text(
              'Add Inventory Item',
              style: TextStyle(
                color: primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Product',
                      labelStyle: TextStyle(color: primaryGreen),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: primaryGreen),
                      ),
                    ),
                    hint: const Text('Select Product'),
                    value: selectedProductId,
                    items: _products.map((p) {
                      return DropdownMenuItem(
                        value: p.productId,
                        child: Text('${p.productName} (${p.category})'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() => selectedProductId = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: quantityController,
                    decoration: InputDecoration(
                      labelText: 'Quantity',
                      labelStyle: TextStyle(color: primaryGreen),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: primaryGreen),
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      quantity = int.tryParse(value) ?? 1;
                      if (quantity < 1) quantity = 1;
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, null),
                child: TextStyle(color: Colors.grey[600]) != null
                    ? Text('Cancel', style: TextStyle(color: Colors.grey[600]))
                    : const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (selectedProductId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please select a product')),
                    );
                    return;
                  }
                  Navigator.pop(context, {
                    'productId': selectedProductId,
                    'quantity': quantity,
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  foregroundColor: pureWhite,
                ),
                child: const Text('Add'),
              ),
            ],
          );
        },
      ),
    );

    if (result != null) {
      try {
        final inv = InventoryModel(
          inventoryId: _firestore.inventory.doc().id,
          productId: result['productId'],
          branchId: 'BR001',
          quantity: result['quantity'],
          lastUpdated: DateTime.now(),
        );
        await _firestore.addInventory(inv);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Inventory added successfully!'),
            backgroundColor: primaryGreen,
          ),
        );
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: alertRed),
        );
      }
    }
  }

  Future<void> _editInventoryItem(Map<String, dynamic> item) async {
    int quantity = item['stock'];
    final quantityController = TextEditingController(text: quantity.toString());

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: pureWhite,
            title: Text(
              'Edit Inventory Item',
              style: TextStyle(
                color: primaryGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Product: ${item['productName']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Current Stock: ${item['stock']} pcs',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: quantityController,
                  decoration: InputDecoration(
                    labelText: 'New Quantity',
                    labelStyle: TextStyle(color: primaryGreen),
                    focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: primaryGreen),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    quantity = int.tryParse(value) ?? 1;
                    if (quantity < 1) quantity = 1;
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, null),
                child: Text(
                  'Cancel',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context, {
                    'inventoryId': item['inventoryId'],
                    'productId': item['productId'],
                    'quantity': quantity,
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGreen,
                  foregroundColor: pureWhite,
                ),
                child: const Text('Update'),
              ),
            ],
          );
        },
      ),
    );

    if (result != null) {
      try {
        final inv = InventoryModel(
          inventoryId: result['inventoryId'],
          productId: result['productId'],
          branchId: 'BR001',
          quantity: result['quantity'],
          lastUpdated: DateTime.now(),
        );
        await _firestore.updateInventory(inv);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Inventory updated successfully!'),
            backgroundColor: primaryGreen,
          ),
        );
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: alertRed),
        );
      }
    }
  }

  Future<void> _deleteInventoryItem(
    String inventoryId,
    String productName,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: pureWhite,
        title: const Text(
          'Delete Inventory Item',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete inventory for "$productName"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: alertRed,
              foregroundColor: pureWhite,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _firestore.deleteInventory(inventoryId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Inventory item deleted successfully!'),
            backgroundColor: primaryGreen,
          ),
        );
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: alertRed),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredItems = _filteredItems;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: _loading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(primaryGreen),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  const Text(
                    'Inventory status & demand forecast',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // KPI Summaries
                  Row(
                    children: [
                      _SummaryCard(
                        label: 'Total SKUs',
                        value: '$_totalSKUs',
                        icon: Icons.inventory,
                        color: primaryGreen,
                        cardColor: pureWhite,
                      ),
                      const SizedBox(width: 12),
                      _SummaryCard(
                        label: 'Low stock alerts',
                        value: '$_lowStockItems',
                        icon: Icons.warning,
                        color: _lowStockItems > 0 ? alertRed : primaryGreen,
                        cardColor: pureWhite,
                      ),
                      const SizedBox(width: 12),
                      _SummaryCard(
                        label: 'Fast moving items',
                        value: '$_fastMovingItems',
                        icon: Icons.trending_up,
                        color: alertYellow,
                        cardColor: pureWhite,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Search + Filter + New row
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search item',
                            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear, color: primaryGreen),
                                    onPressed: () {
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                          ),
                          onChanged: (query) {
                            setState(() => _searchQuery = query);
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Filter coming soon')),
                          );
                        },
                        icon: const Icon(Icons.filter_alt_outlined, size: 18),
                        label: const Text('Filter'),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: _addInventoryItem,
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('New'),
                        style: ElevatedButton.styleFrom(backgroundColor: primaryGreen),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Layout Table
                  Expanded(
                    child: Card(
                      color: pureWhite,
                      surfaceTintColor: pureWhite,
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columnSpacing: 24,
                              headingRowColor: MaterialStateProperty.all(
                                lightGreenBg,
                              ),
                              columns: [
                                DataColumn(
                                  label: Text(
                                    'Product',
                                    style: TextStyle(
                                      color: primaryGreen,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Stock',
                                    style: TextStyle(
                                      color: primaryGreen,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Reorder pt.',
                                    style: TextStyle(
                                      color: primaryGreen,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Movement',
                                    style: TextStyle(
                                      color: primaryGreen,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Status',
                                    style: TextStyle(
                                      color: primaryGreen,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Text(
                                    'Actions',
                                    style: TextStyle(
                                      color: primaryGreen,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                              rows: filteredItems.map((item) {
                                final isLow =
                                    item['status'] == 'Low stock' ||
                                    item['status'] == 'Out of stock';
                                final isNotFound =
                                    (item['productName'] as String).startsWith(
                                      'Product Not Found',
                                    );

                                // Adaptive status color configuration
                                Color badgeBgColor = lightGreenBg;
                                Color badgeTextColor = primaryGreen;
                                if (isLow) {
                                  badgeBgColor = lightRedBg;
                                  badgeTextColor = alertRed;
                                }

                                Color movementBgColor = lightGreenBg;
                                Color movementTextColor = primaryGreen;
                                if (item['movement'] == 'Slow') {
                                  movementBgColor = lightYellowBg;
                                  movementTextColor = Colors.amber.shade900;
                                } else if (item['movement'] == 'Out') {
                                  movementBgColor = lightRedBg;
                                  movementTextColor = alertRed;
                                }

                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            item['productName'] ?? 'Unknown',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w500,
                                              color: isNotFound
                                                  ? alertRed
                                                  : Colors.black87,
                                            ),
                                          ),
                                          if (isNotFound)
                                            Text(
                                              '⚠️ Product ID: ${item['productId']} missing',
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: alertRed.withOpacity(
                                                  0.8,
                                                ),
                                              ),
                                            ),
                                          if (item['category'] != null &&
                                              item['category'] != 'Unknown' &&
                                              !isNotFound)
                                            Text(
                                              item['category'],
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey[500],
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        '${item['stock']} pcs',
                                        style: TextStyle(
                                          fontWeight: isLow
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          color: isLow
                                              ? alertRed
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text('${item['reorderPoint']} pcs'),
                                    ),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: movementBgColor,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          item['movement'] ?? 'Unknown',
                                          style: TextStyle(
                                            color: movementTextColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: badgeBgColor,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          item['status'] ?? 'Ok',
                                          style: TextStyle(
                                            color: badgeTextColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Row(
                                        children: [
                                          IconButton(
                                            icon: Icon(
                                              Icons.edit,
                                              size: 18,
                                              color: primaryGreen,
                                            ),
                                            onPressed: () =>
                                                _editInventoryItem(item),
                                            tooltip: 'Edit',
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete,
                                              size: 18,
                                              color: alertRed,
                                            ),
                                            onPressed: () =>
                                                _deleteInventoryItem(
                                                  item['inventoryId'],
                                                  item['productName'],
                                                ),
                                            tooltip: 'Delete',
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                        ),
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
  final IconData icon;
  final Color color;
  final Color cardColor;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.cardColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        color: cardColor,
        surfaceTintColor: cardColor,
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: color == Colors.amber
                            ? Colors.amber.shade900
                            : color,
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
