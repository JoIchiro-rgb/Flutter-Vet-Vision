import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/sale_model.dart';
import 'package:vet_vision/models/product_model.dart';
import 'package:vet_vision/models/inventory_model.dart';
import 'package:vet_vision/util/constant.dart';

class Forecasting extends StatefulWidget {
  const Forecasting({super.key});

  @override
  State<Forecasting> createState() => _ForecastingState();
}

class _ForecastingState extends State<Forecasting> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  String _errorMessage = '';
  String _searchQuery = '';

  // Data
  List<ProductModel> _products = [];
  List<Map<String, dynamic>> _productSalesData = [];
  Map<String, int> _inventoryMap = {};
  Map<String, List<Map<String, dynamic>>> _productMonthlySales = {};
  String? _selectedProductId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _errorMessage = '';
    });
    try {
      // ✅ FIX: Use "product" collection (singular), not "products"
      final productSnapshot = await _firestore.product.get();
      print('✅ Products found: ${productSnapshot.docs.length}');

      if (productSnapshot.docs.isEmpty) {
        _useMockData();
        setState(() => _loading = false);
        return;
      }

      _products = productSnapshot.docs
          .map(
            (doc) => ProductModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            ),
          )
          .toList();

      // Load inventory
      final inventorySnapshot = await _firestore.inventory.get();
      _inventoryMap = {};
      for (var doc in inventorySnapshot.docs) {
        final inv = InventoryModel.fromMap(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
        _inventoryMap[inv.productId] =
            (_inventoryMap[inv.productId] ?? 0) + inv.quantity;
      }

      // Load sales
      final salesSnapshot = await _firestore.sales.get();
      final sales = salesSnapshot.docs
          .map(
            (doc) =>
                SaleModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
          )
          .toList();

      _productMonthlySales = {};
      Map<String, List<int>> monthlyCounts = {};

      for (var sale in sales) {
        try {
          final itemsSnapshot = await _firestore.sales
              .doc(sale.saleId)
              .collection('items')
              .get();

          for (var itemDoc in itemsSnapshot.docs) {
            final itemData = itemDoc.data() as Map<String, dynamic>;
            final productId = itemData['productId'];
            if (productId != null && productId.isNotEmpty) {
              final monthKey = DateFormat('yyyy-MM').format(sale.saleDate);
              monthlyCounts.putIfAbsent(productId, () => []);
              final qty = (itemData['quantity'] ?? 1) as int;
              monthlyCounts[productId]!.add(qty);
            }
          }
        } catch (e) {
          // No items subcollection - skip
        }
      }

      // Build product sales data
      _productSalesData = [];
      for (var product in _products) {
        final totalStock = _inventoryMap[product.productId] ?? 0;
        final monthData = monthlyCounts[product.productId] ?? [];
        final avgMonthlySales = monthData.isNotEmpty
            ? (monthData.reduce((a, b) => a + b) / monthData.length).round()
            : 0;
        final predictedNeed = (avgMonthlySales * 1.2).round();

        _productSalesData.add({
          'productId': product.productId,
          'productName': product.productName,
          'category': product.category,
          'unitPrice': product.unitPrice,
          'currentStock': totalStock,
          'avgMonthlySales': avgMonthlySales,
          'predictedNeed': predictedNeed,
          'reorderPoint': 20,
          'monthlyData': monthData,
        });
      }

      // Sort by product name
      _productSalesData.sort(
        (a, b) => (a['productName'] ?? '').compareTo(b['productName'] ?? ''),
      );

      if (_productSalesData.isNotEmpty && _selectedProductId == null) {
        _selectedProductId = _productSalesData[0]['productId'];
      }
    } catch (e) {
      print('❌ Error loading data: $e');
      _useMockData();
    }
    setState(() => _loading = false);
  }

  void _useMockData() {
    print('📦 Using mock data (no products found in Firestore)');
    _productSalesData = [
      {
        'productId': 'PRD001',
        'productName': 'NexGard Spectra',
        'category': 'Medicine',
        'unitPrice': 1450.0,
        'currentStock': 25,
        'avgMonthlySales': 18,
        'predictedNeed': 22,
        'reorderPoint': 20,
        'monthlyData': [15, 20, 18, 22, 16, 19],
      },
      {
        'productId': 'PRD002',
        'productName': 'Frontline Plus',
        'category': 'Medicine',
        'unitPrice': 980.0,
        'currentStock': 30,
        'avgMonthlySales': 12,
        'predictedNeed': 15,
        'reorderPoint': 15,
        'monthlyData': [10, 14, 12, 15, 11, 13],
      },
      {
        'productId': 'PRD003',
        'productName': 'Royal Canin Dog Food',
        'category': 'Food',
        'unitPrice': 3200.0,
        'currentStock': 8,
        'avgMonthlySales': 25,
        'predictedNeed': 30,
        'reorderPoint': 20,
        'monthlyData': [20, 28, 25, 30, 22, 26],
      },
      {
        'productId': 'PRD004',
        'productName': 'Royal Canin Cat Food',
        'category': 'Food',
        'unitPrice': 2950.0,
        'currentStock': 12,
        'avgMonthlySales': 20,
        'predictedNeed': 24,
        'reorderPoint': 15,
        'monthlyData': [18, 22, 20, 24, 18, 21],
      },
      {
        'productId': 'PRD005',
        'productName': 'Metacam',
        'category': 'Medicine',
        'unitPrice': 850.0,
        'currentStock': 45,
        'avgMonthlySales': 8,
        'predictedNeed': 10,
        'reorderPoint': 10,
        'monthlyData': [8, 7, 10, 9, 8, 7],
      },
      {
        'productId': 'PRD006',
        'productName': 'Virbac C.E.T. Toothpaste',
        'category': 'Dental Care',
        'unitPrice': 420.0,
        'currentStock': 40,
        'avgMonthlySales': 10,
        'predictedNeed': 12,
        'reorderPoint': 10,
        'monthlyData': [9, 12, 10, 11, 10, 9],
      },
      {
        'productId': 'PRD007',
        'productName': 'Anti-Rabies Vaccine',
        'category': 'Vaccine',
        'unitPrice': 650.0,
        'currentStock': 50,
        'avgMonthlySales': 15,
        'predictedNeed': 18,
        'reorderPoint': 15,
        'monthlyData': [14, 18, 15, 17, 14, 16],
      },
      {
        'productId': 'PRD008',
        'productName': 'Syringe 5mL',
        'category': 'Medical Supply',
        'unitPrice': 25.0,
        'currentStock': 100,
        'avgMonthlySales': 45,
        'predictedNeed': 54,
        'reorderPoint': 30,
        'monthlyData': [40, 50, 45, 55, 42, 48],
      },
      {
        'productId': 'PRD009',
        'productName': 'Otilak Ear Drops',
        'category': 'Medicine',
        'unitPrice': 380.0,
        'currentStock': 20,
        'avgMonthlySales': 14,
        'predictedNeed': 17,
        'reorderPoint': 12,
        'monthlyData': [12, 16, 14, 18, 13, 15],
      },
      {
        'productId': 'PRD010',
        'productName': 'Bravecto',
        'category': 'Medicine',
        'unitPrice': 1750.0,
        'currentStock': 15,
        'avgMonthlySales': 22,
        'predictedNeed': 26,
        'reorderPoint': 20,
        'monthlyData': [20, 25, 22, 28, 20, 23],
      },
    ];
    if (_productSalesData.isNotEmpty) {
      _selectedProductId = _productSalesData[0]['productId'];
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    if (_searchQuery.isEmpty) return _productSalesData;
    return _productSalesData.where((p) {
      final name = (p['productName'] ?? '').toLowerCase();
      final category = (p['category'] ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || category.contains(query);
    }).toList();
  }

  Map<String, dynamic>? get _selectedProduct {
    if (_selectedProductId == null) return null;
    try {
      return _filteredProducts.firstWhere(
        (p) => p['productId'] == _selectedProductId,
      );
    } catch (e) {
      return _filteredProducts.isNotEmpty ? _filteredProducts.first : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProducts;
    final selected = _selectedProduct;

    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Demand forecasting',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _PlainDropdown(label: 'All Branches'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Error message if any
                  if (_errorMessage.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppColors.danger),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),
                          TextButton(
                            onPressed: _loadData,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),

                  // Search Bar
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'search product...',
                      prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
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
                  const SizedBox(height: 16),

                  // If no results
                  if (filtered.isEmpty)
                    Expanded(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? 'No products found matching "$_searchQuery"'
                                  : 'No products available',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_searchQuery.isNotEmpty)
                              Text(
                                'Try adjusting your search terms',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[400],
                                ),
                              )
                            else
                              ElevatedButton(
                                onPressed: _loadData,
                                child: const Text('Refresh'),
                              ),
                          ],
                        ),
                      ),
                    )
                  else
                    // Main Content
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Stats Cards
                            if (selected != null)
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final narrow = constraints.maxWidth < 700;
                                  final cards = [
                                    _StatCard(
                                      label: 'Stock right now',
                                      value: '${selected['currentStock']} pcs',
                                      alert: (selected['currentStock'] ?? 0) <
                                          (selected['predictedNeed'] ?? 0),
                                      icon: Icons.inventory_2_outlined,
                                    ),
                                    _StatCard(
                                      label: 'Average sold per month',
                                      value: '${selected['avgMonthlySales']} pcs',
                                      icon: Icons.trending_up,
                                    ),
                                    _StatCard(
                                      label: 'Predicted need next month',
                                      value: '${selected['predictedNeed']} pcs',
                                      icon: Icons.calendar_today_outlined,
                                    ),
                                  ];
                                  if (narrow) {
                                    return Column(
                                      children: [
                                        for (final c in cards) ...[
                                          c,
                                          const SizedBox(height: 12),
                                        ],
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      for (int i = 0; i < cards.length; i++) ...[
                                        Expanded(child: cards[i]),
                                        if (i != cards.length - 1)
                                          const SizedBox(width: 12),
                                      ],
                                    ],
                                  );
                                },
                              ),

                            const SizedBox(height: 24),

                            // Monthly sales strip: last months + prediction
                            if (selected != null) ...[
                              const Text(
                                'Monthly sales — last months + prediction',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildMonthlyStrip(selected),
                              const SizedBox(height: 24),
                            ],

                            // Chart + side info cards
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final narrow = constraints.maxWidth < 900;
                                final chartCard = Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          selected?['productName'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        SizedBox(
                                          height: 220,
                                          child: _buildChart(selected),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                                final sideCards = Column(
                                  children: [
                                    _InfoCard(
                                      icon: Icons.trending_up,
                                      iconColor: AppColors.success,
                                      title: 'Stock after ordering',
                                      body:
                                          'Updates once an order is placed for this product, keeping stock ahead of predicted demand.',
                                    ),
                                    const SizedBox(height: 16),
                                    _InfoCard(
                                      icon: Icons.warning_amber_rounded,
                                      iconColor: AppColors.danger,
                                      title: 'You need to order',
                                      body:
                                          'Based on predicted demand next month versus current stock on hand.',
                                    ),
                                  ],
                                );
                                if (narrow) {
                                  return Column(
                                    children: [
                                      chartCard,
                                      const SizedBox(height: 16),
                                      sideCards,
                                    ],
                                  );
                                }
                                return IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Expanded(flex: 2, child: chartCard),
                                      const SizedBox(width: 16),
                                      Expanded(child: sideCards),
                                    ],
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 24),

                            // Product List
                            const Text(
                              'Product list',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Card(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columnSpacing: 24,
                                  columns: const [
                                    DataColumn(label: Text('Product')),
                                    DataColumn(label: Text('Stock')),
                                    DataColumn(label: Text('Avg Monthly')),
                                    DataColumn(label: Text('Predicted')),
                                    DataColumn(label: Text('Status')),
                                  ],
                                  rows: filtered.map((p) {
                                    final stock = p['currentStock'] ?? 0;
                                    final predicted = p['predictedNeed'] ?? 0;
                                    final isLow = stock < predicted;
                                    final isSelected =
                                        p['productId'] == _selectedProductId;
                                    return DataRow(
                                      selected: isSelected,
                                      onSelectChanged: (selected) {
                                        if (selected == true) {
                                          setState(() {
                                            _selectedProductId = p['productId'];
                                          });
                                        }
                                      },
                                      cells: [
                                        DataCell(
                                          Text(
                                            p['productName'] ?? 'Unknown',
                                            style: TextStyle(
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        DataCell(Text('$stock pcs')),
                                        DataCell(
                                          Text(
                                            '${p['avgMonthlySales'] ?? 0} pcs',
                                          ),
                                        ),
                                        DataCell(
                                          Text(
                                            '${p['predictedNeed'] ?? 0} pcs',
                                          ),
                                        ),
                                        DataCell(
                                          _Pill(
                                            label: isLow ? 'Low' : 'OK',
                                            bg: isLow
                                                ? AppColors.dangerBg
                                                : AppColors.successBg,
                                            fg: isLow
                                                ? AppColors.danger
                                                : AppColors.success,
                                          ),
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
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildMonthlyStrip(Map<String, dynamic> selected) {
    final monthlyData = (selected['monthlyData'] as List?) ?? [];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'];
    final recent = monthlyData.length > 5
        ? monthlyData.sublist(monthlyData.length - 5)
        : monthlyData;
    final labels = months.sublist(0, recent.length);

    return SizedBox(
      height: 84,
      child: Row(
        children: [
          for (int i = 0; i < recent.length; i++) ...[
            Expanded(
              child: _MonthTile(
                label: labels[i],
                value: '${recent[i]} pcs',
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: _MonthTile(
              label: 'Next',
              value: '${selected['predictedNeed'] ?? 0} pcs',
              predicted: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(Map<String, dynamic>? selectedProduct) {
    if (selectedProduct == null) {
      return const Center(
        child: Text(
          'Select a product to view chart',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final monthlyData = selectedProduct['monthlyData'] as List<int>? ?? [];
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'];

    List<FlSpot> spots = [];
    if (monthlyData.isNotEmpty) {
      final data = monthlyData.take(6).toList();
      for (int i = 0; i < data.length && i < months.length; i++) {
        spots.add(FlSpot(i.toDouble(), data[i].toDouble()));
      }
    } else {
      final baseValue = (selectedProduct['avgMonthlySales'] ?? 50).toDouble();
      if (baseValue > 0) {
        spots = List.generate(6, (index) {
          final variation = (index % 3 - 1) * baseValue * 0.15;
          return FlSpot(index.toDouble(), baseValue + variation);
        });
      } else {
        spots = List.generate(6, (index) => FlSpot(index.toDouble(), 0));
      }
    }

    if (spots.isEmpty) {
      spots = List.generate(6, (index) => FlSpot(index.toDouble(), 0));
    }

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx >= 0 && idx < months.length) {
                  return Text(
                    months[idx],
                    style: const TextStyle(fontSize: 12),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey[300]!, width: 1),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.primary,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: spots.any((s) => s.y > 0),
              color: AppColors.primary.withOpacity(0.15),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlainDropdown extends StatelessWidget {
  final String label;
  const _PlainDropdown({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(kFieldRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
          const SizedBox(width: 6),
          const Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool alert;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = alert ? AppColors.danger : AppColors.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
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
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  if (alert)
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Text(
                        'Warning: less than predicted need',
                        style: TextStyle(fontSize: 10, color: AppColors.danger),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  const _InfoCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthTile extends StatelessWidget {
  final String label;
  final String value;
  final bool predicted;
  const _MonthTile({required this.label, required this.value, this.predicted = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: predicted ? AppColors.primaryLight : AppColors.cardWhite,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: predicted ? AppColors.primary : AppColors.border,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          if (predicted)
            Container(
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Predicted',
                style: TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Pill({required this.label, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(4)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }
}
