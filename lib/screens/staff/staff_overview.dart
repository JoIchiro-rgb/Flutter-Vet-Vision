import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/sale_model.dart';
import 'package:vet_vision/util/constant.dart';

class StaffOverview extends StatefulWidget {
  final String branchId;
  final String branchName;

  const StaffOverview({
    super.key,
    required this.branchId,
    required this.branchName,
  });

  @override
  State<StaffOverview> createState() => _StaffOverviewState();
}

class _StaffOverviewState extends State<StaffOverview> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  double _todaySales = 0;
  int _patientsToday = 0;
  int _lowStockItems = 0;
  Map<String, double> _weeklySales = {};
  double _serviceRevenue = 0;
  double _productRevenue = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final branchId = widget.branchId;

      // Fetch sales for this branch
      final salesSnapshot = await _firestore.sales
          .where('branchId', isEqualTo: branchId)
          .get();

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final weekStart = today.subtract(Duration(days: today.weekday - 1));

      double todayTotal = 0;
      Map<String, double> weekSales = {};

      for (var doc in salesSnapshot.docs) {
        final sale = SaleModel.fromMap(
          doc.id,
          doc.data() as Map<String, dynamic>,
        );
        final saleDate = sale.saleDate;
        // Sum today
        if (saleDate.year == today.year &&
            saleDate.month == today.month &&
            saleDate.day == today.day) {
          todayTotal += sale.totalAmount;
        }
        // Weekly
        if (saleDate.isAfter(weekStart) &&
            saleDate.isBefore(weekStart.add(const Duration(days: 7)))) {
          final dayKey = DateFormat('E').format(saleDate);
          weekSales[dayKey] = (weekSales[dayKey] ?? 0) + sale.totalAmount;
        }
      }

      _todaySales = todayTotal;
      _weeklySales = weekSales;

      // Low stock items (inventory for this branch)
      final invSnapshot = await _firestore.inventory
          .where('branchId', isEqualTo: branchId)
          .get();
      _lowStockItems = invSnapshot.docs
          .where((doc) => (doc['quantity'] ?? 0) < 20)
          .length;

      // Patients today (pets with visits today)
      final recordsSnapshot = await _firestore.medicalRecords
          .where('branchId', isEqualTo: branchId)
          .get();
      int patientCount = 0;
      for (var doc in recordsSnapshot.docs) {
        final date = DateTime.parse(doc['visitDate']);
        if (date.year == today.year &&
            date.month == today.month &&
            date.day == today.day) {
          patientCount++;
        }
      }
      _patientsToday = patientCount;

      // Mock service/product revenue breakdown (for chart)
      _serviceRevenue = _todaySales * 0.7;
      _productRevenue = _todaySales * 0.3;
    } catch (e) {
      print('Error loading staff overview: $e');
    }
    setState(() => _loading = false);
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
                    'My Branch - ${widget.branchName}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${widget.branchName} Branch — Staff access',
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 20),

                  // KPI Cards
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 3,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.6,
                    children: [
                      _KpiCard(
                        title: "Today's Sales",
                        value: '₱${_todaySales.toStringAsFixed(0)}',
                        subtitle: '12% vs yesterday',
                        icon: Icons.attach_money,
                        color: AppColors.primary,
                      ),
                      _KpiCard(
                        title: 'Patients today',
                        value: '$_patientsToday',
                        subtitle: '8% vs yesterday',
                        icon: Icons.people,
                        color: AppColors.info,
                      ),
                      _KpiCard(
                        title: 'Low stock items',
                        value: '$_lowStockItems',
                        subtitle: 'Needs attention',
                        icon: Icons.warning,
                        color: AppColors.danger,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  const Text(
                    'My branch sales this week',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 200,
                            child: BarChart(
                              BarChartData(
                                alignment: BarChartAlignment.spaceAround,
                                maxY: 20000,
                                barGroups: _weeklySales.entries.map((entry) {
                                  final idx = _weeklySales.keys
                                      .toList()
                                      .indexOf(entry.key);
                                  return BarChartGroupData(
                                    x: idx,
                                    barRods: [
                                      BarChartRodData(
                                        toY: entry.value,
                                        color: AppColors.primary,
                                        width: 28,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  );
                                }).toList(),
                                titlesData: FlTitlesData(
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 30,
                                      getTitlesWidget: (value, meta) {
                                        final keys = _weeklySales.keys.toList();
                                        if (value.toInt() >= 0 &&
                                            value.toInt() < keys.length) {
                                          return Padding(
                                            padding: const EdgeInsets.only(
                                              top: 8,
                                            ),
                                            child: Text(
                                              keys[value.toInt()],
                                              style: const TextStyle(
                                                fontSize: 12,
                                              ),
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
                                          style: const TextStyle(fontSize: 11),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                gridData: const FlGridData(show: true),
                                borderData: FlBorderData(show: false),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _buildLegendItem(
                                AppColors.primary,
                                'Services',
                                '${(_serviceRevenue / (_serviceRevenue + _productRevenue) * 100).toStringAsFixed(1)}%',
                              ),
                              const SizedBox(width: 24),
                              _buildLegendItem(
                                AppColors.warning,
                                'Products',
                                '${(_productRevenue / (_serviceRevenue + _productRevenue) * 100).toStringAsFixed(1)}%',
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Services view coming soon',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.medical_services),
                                label: const Text('Services'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 16),
                              ElevatedButton.icon(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Products view coming soon',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.shopping_bag),
                                label: const Text('Products'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.warning,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
    );
  }

  Widget _buildLegendItem(Color color, String label, String percentage) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 8),
        Text('$label: $percentage', style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const Spacer(),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(fontSize: 13, color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }
}
