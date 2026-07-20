import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/sale_model.dart';
import 'package:vet_vision/models/service_model.dart';
import 'package:vet_vision/models/product_model.dart';
import 'package:vet_vision/util/constant.dart';

class SalesAnalytics extends StatefulWidget {
  const SalesAnalytics({super.key});

  @override
  State<SalesAnalytics> createState() => _SalesAnalyticsState();
}

class _SalesAnalyticsState extends State<SalesAnalytics> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  String _errorMessage = '';

  // Data
  Map<String, Map<String, double>> _branchMonthlySales = {};
  List<Map<String, dynamic>> _topServices = [];
  List<Map<String, dynamic>> _topProducts = [];
  double _totalRevenue = 0;
  int _totalTransactions = 0;
  String _topServiceCategory = 'N/A';
  String _topProductCategory = 'N/A';
  double _revenueGrowth = 0;
  Map<String, double> _branchRevenue = {};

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
      // Fetch sales
      final salesSnapshot = await _firestore.sales.get();
      final sales = salesSnapshot.docs
          .map(
            (doc) =>
                SaleModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
          )
          .toList();

      // Fetch services for names
      final servicesSnapshot = await _firestore.services.get();
      final serviceMap = {
        for (var doc in servicesSnapshot.docs)
          doc.id: ServiceModel.fromMap(
            doc.id,
            doc.data() as Map<String, dynamic>,
          ),
      };

      // Fetch products for names
      final productsSnapshot = await _firestore.products.get();
      final productMap = {
        for (var doc in productsSnapshot.docs)
          doc.id: ProductModel.fromMap(
            doc.id,
            doc.data() as Map<String, dynamic>,
          ),
      };

      // Calculate total revenue and transactions
      _totalRevenue = sales.fold(0.0, (sum, sale) => sum + sale.totalAmount);
      _totalTransactions = sales.length;

      // Branch revenue
      _branchRevenue = {};
      for (var sale in sales) {
        _branchRevenue[sale.branchId] =
            (_branchRevenue[sale.branchId] ?? 0) + sale.totalAmount;
      }

      // Group by branch and month for chart
      Map<String, Map<String, double>> branchMonthly = {};
      for (var sale in sales) {
        final branchId = sale.branchId;
        final monthYear = DateFormat('MMM yyyy').format(sale.saleDate);
        branchMonthly.putIfAbsent(branchId, () => {});
        branchMonthly[branchId]![monthYear] =
            (branchMonthly[branchId]![monthYear] ?? 0) + sale.totalAmount;
      }
      _branchMonthlySales = branchMonthly;

      // Get top services (from medical records)
      final recordsSnapshot = await _firestore.medicalRecords.get();
      Map<String, int> serviceCounts = {};
      for (var doc in recordsSnapshot.docs) {
        final serviceId = doc['serviceId'];
        if (serviceId != null) {
          serviceCounts[serviceId] = (serviceCounts[serviceId] ?? 0) + 1;
        }
      }
      final sortedServices = serviceCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      _topServices = sortedServices.take(5).map((entry) {
        final service = serviceMap[entry.key];
        return {
          'name': service?.serviceName ?? entry.key,
          'count': entry.value,
          'revenue': entry.value * 500, // Estimate
        };
      }).toList();

      // Set top service category
      if (_topServices.isNotEmpty) {
        _topServiceCategory = _topServices[0]['name'] ?? 'N/A';
      }

      // Calculate revenue growth (mock for now - compare last 2 months)
      final now = DateTime.now();
      final thisMonth = sales
          .where(
            (s) => s.saleDate.month == now.month && s.saleDate.year == now.year,
          )
          .fold(0.0, (sum, s) => sum + s.totalAmount);
      final lastMonth = sales
          .where(
            (s) =>
                s.saleDate.month == now.month - 1 &&
                s.saleDate.year == now.year,
          )
          .fold(0.0, (sum, s) => sum + s.totalAmount);

      if (lastMonth > 0) {
        _revenueGrowth = ((thisMonth - lastMonth) / lastMonth) * 100;
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading data: $e';
        _loading = false;
      });
      print('Error loading sales analytics: $e');
      return;
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bgCanvas,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(
              child: Text(
                _errorMessage,
                style: const TextStyle(color: AppColors.danger),
              ),
            )
          : SingleChildScrollView(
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
                              'Branch performance comparison',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _PlainDropdown(label: 'Q1 2026'),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Export coming soon')),
                          );
                        },
                        icon: const Icon(Icons.download, size: 16),
                        label: const Text('Export'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Chart + KPIs Row
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 900;
                      final chartCard = Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Sales by branch',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 250,
                                child: _buildBranchChart(),
                              ),
                            ],
                          ),
                        ),
                      );
                      final kpiCard = Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'KPIs this quarter',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildKPIItem(
                                'Avg daily transactions',
                                (_totalTransactions / 30).toStringAsFixed(0),
                                Icons.calendar_today,
                                AppColors.info,
                              ),
                              const SizedBox(height: 14),
                              _buildKPIItem(
                                'Top service category',
                                _topServiceCategory,
                                Icons.medical_services,
                                AppColors.purple,
                              ),
                              const SizedBox(height: 14),
                              _buildKPIItem(
                                'Revenue growth',
                                '${_revenueGrowth > 0 ? '+' : ''}${_revenueGrowth.toStringAsFixed(1)}%',
                                Icons.trending_up,
                                _revenueGrowth >= 0
                                    ? AppColors.success
                                    : AppColors.danger,
                              ),
                            ],
                          ),
                        ),
                      );
                      if (narrow) {
                        return Column(
                          children: [
                            chartCard,
                            const SizedBox(height: 16),
                            kpiCard,
                          ],
                        );
                      }
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 2, child: chartCard),
                            const SizedBox(width: 16),
                            Expanded(child: kpiCard),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Top performing products/services Table
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Top performing products / services',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildTopServicesTable(),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildKPIItem(String label, String value, IconData icon, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBranchChart() {
    if (_branchMonthlySales.isEmpty) {
      return const Center(
        child: Text(
          'No sales data available',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }

    // Get all branch names
    final branches = _branchMonthlySales.keys.toList();
    final colors = [
      AppColors.primary,
      AppColors.info,
      AppColors.purple,
      AppColors.warning,
      AppColors.danger,
    ];

    // Get all months across all branches
    Set<String> allMonths = {};
    for (var branch in branches) {
      allMonths.addAll(_branchMonthlySales[branch]!.keys);
    }
    final monthList = allMonths.toList()..sort();

    double maxY = 10;
    final lines = <LineChartBarData>[];
    for (int i = 0; i < branches.length; i++) {
      final branch = branches[i];
      final spots = <FlSpot>[];
      for (int m = 0; m < monthList.length; m++) {
        final value = _branchMonthlySales[branch]?[monthList[m]] ?? 0;
        spots.add(FlSpot(m.toDouble(), value));
        if (value > maxY) maxY = value;
      }
      final color = colors[i % colors.length];
      lines.add(
        LineChartBarData(
          spots: spots,
          isCurved: true,
          color: color,
          barWidth: 3,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: color.withOpacity(0.12)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 16,
          children: [
            for (int i = 0; i < branches.length; i++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: colors[i % colors.length],
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(branches[i], style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: LineChart(
            LineChartData(
              maxY: maxY * 1.2,
              lineBarsData: lines,
              titlesData: FlTitlesData(
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 30,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx >= 0 && idx < monthList.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            monthList[idx],
                            style: const TextStyle(fontSize: 10),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 50,
                    getTitlesWidget: (value, meta) {
                      if (value == 0) return const Text('');
                      return Text(
                        NumberFormat.compact().format(value),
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
              gridData: const FlGridData(
                show: true,
                drawHorizontalLine: true,
                drawVerticalLine: false,
              ),
              borderData: FlBorderData(show: false),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopServicesTable() {
    if (_topServices.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No service data available',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: DataTable(
          columnSpacing: 12,
          headingRowColor: MaterialStateProperty.all(Colors.grey[50]),
          columns: const [
            DataColumn(
              label: Text(
                'Service',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'Count',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'Revenue (est.)',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            DataColumn(
              label: Text(
                'Trend',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
          rows: _topServices.map((service) {
            final isTop = service == _topServices.first;
            final trendColors = [
              Colors.green,
              Colors.green,
              Colors.orange,
              Colors.orange,
              Colors.red,
            ];
            final trendLabels = ['▲ High', '▲', '■ Stable', '▼', '▼ Low'];
            final idx = _topServices.indexOf(service);
            return DataRow(
              color: isTop ? MaterialStateProperty.all(Colors.blue[50]) : null,
              cells: [
                DataCell(
                  Row(
                    children: [
                      if (isTop)
                        const Icon(Icons.star, color: Colors.amber, size: 16),
                      const SizedBox(width: 4),
                      Text(service['name'] ?? 'Unknown'),
                    ],
                  ),
                ),
                DataCell(Text('${service['count']}')),
                DataCell(
                  Text(
                    '₱${NumberFormat.compact().format(service['revenue'] ?? 0)}',
                  ),
                ),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: trendColors[idx].withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      trendLabels[idx],
                      style: TextStyle(
                        color: trendColors[idx],
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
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
