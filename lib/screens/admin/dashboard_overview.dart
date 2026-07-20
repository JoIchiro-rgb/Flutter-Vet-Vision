import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/sale_model.dart';
import 'package:vet_vision/models/inventory_model.dart';
import 'package:vet_vision/util/constant.dart';

class DashboardOverview extends StatefulWidget {
  const DashboardOverview({super.key});

  @override
  State<DashboardOverview> createState() => _DashboardOverviewState();
}

class _DashboardOverviewState extends State<DashboardOverview> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  int _totalSales = 0;
  double _totalRevenue = 0;
  int _totalClients = 0;
  int _lowStockItems = 0;
  Map<String, int> _branchSales = {};
  List<Map<String, dynamic>> _topServices = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      // Sales
      final salesSnapshot = await _firestore.sales.get();
      _totalSales = salesSnapshot.docs.length;
      _totalRevenue = salesSnapshot.docs.fold<double>(
        0,
        (sum, doc) => sum + (doc['totalAmount'] ?? 0).toDouble(),
      );

      // Clients
      final usersSnapshot = await _firestore.users.get();
      _totalClients = usersSnapshot.docs.length;

      // Low stock items
      final invSnapshot = await _firestore.inventory.get();
      _lowStockItems = invSnapshot.docs
          .where((doc) => (doc['quantity'] ?? 0) < 20)
          .length;

      // Branch sales share
      _branchSales = {};
      for (var doc in salesSnapshot.docs) {
        final branchId = doc['branchId'] ?? 'unknown';
        _branchSales[branchId] = (_branchSales[branchId] ?? 0) + 1;
      }

      // Top services (count by serviceId from medicalRecords)
      final recordsSnapshot = await _firestore.medicalRecords.get();
      final servicesSnapshot = await _firestore.services.get();
      final serviceMap = {
        for (var doc in servicesSnapshot.docs) doc.id: doc['serviceName'],
      };
      Map<String, int> serviceCounts = {};
      for (var doc in recordsSnapshot.docs) {
        final serviceId = doc['serviceId'];
        if (serviceId != null) {
          serviceCounts[serviceId] = (serviceCounts[serviceId] ?? 0) + 1;
        }
      }
      final sorted = serviceCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top3 = sorted.take(3).toList();
      _topServices = top3.map((entry) {
        return {
          'service': serviceMap[entry.key] ?? entry.key,
          'count': entry.value,
          'branch': 'Both',
        };
      }).toList();
    } catch (e) {
      print('Error loading dashboard: $e');
      // fallback
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Overview',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const _BranchDropdown(),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // KPI Cards
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 900;
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: isNarrow ? 2 : 4,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.6,
                        children: [
                          _KpiCard(
                            title: 'Total Sales',
                            value: '₱${_totalRevenue.toStringAsFixed(0)}',
                            subtitle: '12% vs last month',
                          ),
                          _KpiCard(
                            title: 'Client served',
                            value: '$_totalClients',
                            subtitle: '8% vs last month',
                          ),
                          _KpiCard(
                            title: 'Low stock items',
                            value: '$_lowStockItems',
                            subtitle: 'Needs attention',
                            alert: true,
                          ),
                          _KpiCard(
                            title: 'Ibaan vs San Jose',
                            value: _branchSales.isNotEmpty
                                ? '${(_branchSales.values.first / _branchSales.values.reduce((a, b) => a + b) * 100).toStringAsFixed(0)}/${((_branchSales.values.last / _branchSales.values.reduce((a, b) => a + b)) * 100).toStringAsFixed(0)}%'
                                : '0/0%',
                            subtitle: 'Share of total sales',
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Chart + Branch Share row
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isNarrow = constraints.maxWidth < 900;
                      final trendCard = _SectionCard(
                        title: 'Monthly sales trend',
                        child: SizedBox(
                          height: 220,
                          child: _buildTrendChart(),
                        ),
                      );
                      final shareCard = _SectionCard(
                        title: 'Branch share',
                        child: _buildBranchShare(),
                      );
                      if (isNarrow) {
                        return Column(
                          children: [
                            trendCard,
                            const SizedBox(height: 16),
                            shareCard,
                          ],
                        );
                      }
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(flex: 3, child: trendCard),
                            const SizedBox(width: 16),
                            Expanded(flex: 2, child: shareCard),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),

                  // Recent Top Services Table
                  _SectionCard(
                    title: 'Recent top services',
                    padded: false,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        columns: const [
                          DataColumn(label: Text('Service')),
                          DataColumn(label: Text('Branch')),
                          DataColumn(label: Text('Count')),
                          DataColumn(label: Text('Status')),
                        ],
                        rows: _topServices.map((item) {
                          final status = item['count'] > 100
                              ? 'High Demand'
                              : (item['count'] > 50 ? 'Moderate' : 'Low');
                          return DataRow(
                            cells: [
                              DataCell(Text(item['service'])),
                              DataCell(Text(item['branch'])),
                              DataCell(Text('${item['count']}')),
                              DataCell(_StatusPill(status: status)),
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

  Widget _buildTrendChart() {
    const months = ['Nov', 'Dec', 'Jan', 'Feb', 'Mar', 'Apr'];
    const values = [2.5, 4.2, 3.8, 6.1, 5.5, 7.0];

    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx >= 0 && idx < months.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      months[idx],
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
        ),
        barGroups: List.generate(values.length, (i) {
          final isRecent = i >= values.length - 2;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                width: 28,
                borderRadius: BorderRadius.circular(6),
                color: isRecent
                    ? AppColors.primary
                    : AppColors.primary.withOpacity(0.35),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildBranchShare() {
    if (_branchSales.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text('No data yet', style: TextStyle(color: AppColors.textMuted)),
        ),
      );
    }
    final total = _branchSales.values.reduce((a, b) => a + b);
    final entries = _branchSales.entries.toList();
    final barColors = [AppColors.primary, AppColors.primary.withOpacity(0.45)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < entries.length; i++) ...[
          _BranchBar(
            label: entries[i].key,
            fraction: entries[i].value / total,
            color: barColors[i % barColors.length],
          ),
          if (i != entries.length - 1) const SizedBox(height: 20),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (int i = 0; i < entries.length; i++)
              _LegendDot(
                color: barColors[i % barColors.length],
                label:
                    '${entries[i].key} ${(entries[i].value / total * 100).toStringAsFixed(0)}%',
              ),
          ],
        ),
      ],
    );
  }
}

class _BranchDropdown extends StatelessWidget {
  const _BranchDropdown();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(kFieldRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'All Branches',
            style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
          SizedBox(width: 6),
          Icon(Icons.keyboard_arrow_down, size: 18, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final bool padded;
  const _SectionCard({required this.title, required this.child, this.padded = true});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.fromLTRB(padded ? 20 : 0, 20, padded ? 20 : 0, padded ? 20 : 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(left: padded ? 0 : 20, right: padded ? 0 : 20, bottom: 16),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _BranchBar extends StatelessWidget {
  final String label;
  final double fraction;
  final Color color;
  const _BranchBar({required this.label, required this.fraction, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: fraction.clamp(0, 1),
            minHeight: 10,
            backgroundColor: AppColors.bgCanvas,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg = AppColors.successBg;
    Color fg = AppColors.success;
    if (status == 'Moderate') {
      bg = AppColors.warningBg;
      fg = AppColors.warning;
    } else if (status == 'Low') {
      bg = AppColors.dangerBg;
      fg = AppColors.danger;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(kPillRadius)),
      child: Text(
        status,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final bool alert;
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(
          color: alert ? AppColors.danger.withOpacity(0.4) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: alert ? AppColors.danger : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (!alert)
                const Icon(Icons.arrow_upward, size: 12, color: AppColors.success),
              if (alert)
                const Icon(Icons.warning_amber_rounded, size: 13, color: AppColors.danger),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: alert ? AppColors.danger : AppColors.success,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
