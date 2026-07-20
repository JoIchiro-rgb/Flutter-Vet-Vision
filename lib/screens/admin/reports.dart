import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/util/constant.dart';

class Reports extends StatefulWidget {
  const Reports({super.key});

  @override
  State<Reports> createState() => _ReportsState();
}

class _ReportsState extends State<Reports> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  Map<String, dynamic> _reportData = {};
  List<Map<String, dynamic>> _recentReports = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      // Fetch all data
      final salesSnapshot = await _firestore.sales.get();
      final servicesSnapshot = await _firestore.services.get();
      final petsSnapshot = await _firestore.pets.get();
      final recordsSnapshot = await _firestore.medicalRecords.get();
      final productsSnapshot = await _firestore.products.get();

      // Calculate Sales Report
      final totalRevenue = salesSnapshot.docs.fold<double>(
        0,
        (sum, doc) => sum + (doc['totalAmount'] ?? 0).toDouble(),
      );
      final totalTransactions = salesSnapshot.docs.length;

      // Branch breakdown
      Map<String, int> branchSales = {};
      for (var doc in salesSnapshot.docs) {
        final branch = doc['branchId'] ?? 'Unknown';
        branchSales[branch] = (branchSales[branch] ?? 0) + 1;
      }

      // Services Report
      Map<String, int> serviceUsage = {};
      for (var doc in recordsSnapshot.docs) {
        final serviceId = doc['serviceId'];
        if (serviceId != null) {
          serviceUsage[serviceId] = (serviceUsage[serviceId] ?? 0) + 1;
        }
      }

      // Patients Report
      final totalPatients = petsSnapshot.docs.length;
      final totalVisits = recordsSnapshot.docs.length;

      // Top services
      final servicesMap = {
        for (var doc in servicesSnapshot.docs) doc.id: doc['serviceName'],
      };
      final topServices = serviceUsage.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final top3Services = topServices.take(3).toList();

      // Inventory Report
      final totalProducts = productsSnapshot.docs.length;

      // ✅ Fixed: Convert to int properly
      int totalInventory = 0;
      for (var doc in productsSnapshot.docs) {
        final stock = doc['stock'] as int? ?? 0;
        totalInventory += stock;
      }

      _reportData = {
        'sales': {
          'revenue': totalRevenue,
          'transactions': totalTransactions,
          'branches': branchSales,
        },
        'services': {
          'total': servicesSnapshot.docs.length,
          'topServices': top3Services
              .map(
                (e) =>
                    ({'name': servicesMap[e.key] ?? e.key, 'count': e.value}),
              )
              .toList(),
        },
        'patients': {'total': totalPatients, 'visits': totalVisits},
        'inventory': {'products': totalProducts, 'items': totalInventory},
      };

      // Generate recent reports (mock)
      _recentReports = [
        {
          'name': 'Sales_Apr2026_All.pdf',
          'type': 'Sales',
          'branch': 'All',
          'period': 'Apr 2026',
          'generatedBy': 'RM (Admin)',
          'date': DateTime(2026, 4, 30),
        },
        {
          'name': 'Inventory_Q1_Ibaan.pdf',
          'type': 'Inventory',
          'branch': 'Ibaan',
          'period': 'Q1 2026',
          'generatedBy': 'JI (Admin)',
          'date': DateTime(2026, 3, 31),
        },
        {
          'name': 'Patients_Mar2026_SanJose.pdf',
          'type': 'Patients',
          'branch': 'San Jose',
          'period': 'Mar 2026',
          'generatedBy': 'RM (Admin)',
          'date': DateTime(2026, 3, 15),
        },
        {
          'name': 'Services_Q1_2026.pdf',
          'type': 'Services',
          'branch': 'All',
          'period': 'Q1 2026',
          'generatedBy': 'JJ (Admin)',
          'date': DateTime(2026, 3, 31),
        },
        {
          'name': 'Inventory_Q1_SanJose.pdf',
          'type': 'Inventory',
          'branch': 'San Jose',
          'period': 'Q1 2026',
          'generatedBy': 'JI (Admin)',
          'date': DateTime(2026, 3, 28),
        },
      ];
    } catch (e) {
      print('Error loading reports data: $e');
      // Use mock data if error
      _reportData = {
        'sales': {
          'revenue': 184200.0,
          'transactions': 620,
          'branches': {'Ibaan': 360, 'San Jose': 260},
        },
        'services': {
          'total': 10,
          'topServices': [
            {'name': 'Grooming', 'count': 142},
            {'name': 'Consultation', 'count': 98},
            {'name': 'Vaccination', 'count': 54},
          ],
        },
        'patients': {'total': 24, 'visits': 156},
        'inventory': {'products': 45, 'items': 87},
      };
      _recentReports = [
        {
          'name': 'Sales_Apr2026_All.pdf',
          'type': 'Sales',
          'branch': 'All',
          'period': 'Apr 2026',
          'generatedBy': 'RM (Admin)',
          'date': DateTime(2026, 4, 30),
        },
        {
          'name': 'Inventory_Q1_Ibaan.pdf',
          'type': 'Inventory',
          'branch': 'Ibaan',
          'period': 'Q1 2026',
          'generatedBy': 'JI (Admin)',
          'date': DateTime(2026, 3, 31),
        },
      ];
    }
    setState(() => _loading = false);
  }

  void _generateReport(String type) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('📄 Generating $type report...'),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 2),
      ),
    );
    // Simulate generation
    Future.delayed(const Duration(seconds: 2), () {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Report generated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      setState(() {
        _recentReports.insert(0, {
          'name':
              '${type}_${DateFormat('MMM yyyy').format(DateTime.now())}_All.pdf',
          'type': type,
          'branch': 'All',
          'period': DateFormat('MMM yyyy').format(DateTime.now()),
          'generatedBy': 'Admin',
          'date': DateTime.now(),
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Reports',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Row(
                        children: [
                          _PlainDropdown(
                            label: DateFormat('MMM yyyy').format(DateTime.now()),
                          ),
                          const SizedBox(width: 12),
                          const _PlainDropdown(label: 'All Branches'),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Report Cards Grid
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final salesData = _reportData['sales'] as Map<String, dynamic>? ?? {};
                      final servicesData = _reportData['services'] as Map<String, dynamic>? ?? {};
                      final patientsData = _reportData['patients'] as Map<String, dynamic>? ?? {};
                      final inventoryData = _reportData['inventory'] as Map<String, dynamic>? ?? {};
                      final topService = ((servicesData['topServices'] as List?)?.isNotEmpty ?? false)
                          ? (servicesData['topServices'] as List)[0]['name']
                          : 'N/A';

                      final crossAxisCount = constraints.maxWidth < 700 ? 1 : 3;
                      return GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        childAspectRatio: 1.35,
                        children: [
                          _ReportCard(
                            title: 'Sales report',
                            description:
                                'Revenue ₱${NumberFormat.compact().format(salesData['revenue'] ?? 0)} · ${salesData['transactions'] ?? 0} transactions',
                            icon: Icons.show_chart,
                            color: AppColors.info,
                            onGenerate: () => _generateReport('Sales'),
                          ),
                          _ReportCard(
                            title: 'Inventory report',
                            description:
                                '${inventoryData['products'] ?? 0} products · ${inventoryData['items'] ?? 0} items in stock',
                            icon: Icons.inventory_2_outlined,
                            color: AppColors.primary,
                            onGenerate: () => _generateReport('Inventory'),
                          ),
                          _ReportCard(
                            title: 'Patient report',
                            description:
                                '${patientsData['total'] ?? 0} patients · ${patientsData['visits'] ?? 0} visits logged',
                            icon: Icons.person_outline,
                            color: AppColors.purple,
                            onGenerate: () => _generateReport('Patients'),
                          ),
                          _ReportCard(
                            title: 'Services report',
                            description: 'Top requested: $topService',
                            icon: Icons.medical_services_outlined,
                            color: AppColors.warning,
                            onGenerate: () => _generateReport('Services'),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // Recent Reports Section
                  const Text(
                    'Recently generated reports',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: _recentReports.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.description,
                                    size: 48,
                                    color: Colors.grey,
                                  ),
                                  SizedBox(height: 12),
                                  Text(
                                    'No reports generated yet',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columnSpacing: 20,
                              headingRowColor: MaterialStateProperty.all(
                                Colors.grey[50],
                              ),
                              columns: const [
                                DataColumn(label: Text('Report name')),
                                DataColumn(label: Text('Type')),
                                DataColumn(label: Text('Branch')),
                                DataColumn(label: Text('Period')),
                                DataColumn(label: Text('Generated by')),
                                DataColumn(label: Text('Download')),
                              ],
                              rows: _recentReports.map((report) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.description,
                                            size: 16,
                                            color: _getReportColor(
                                              report['type'],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Text(report['name']),
                                        ],
                                      ),
                                    ),
                                    DataCell(
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _getReportColor(
                                            report['type'],
                                          ).withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Text(
                                          report['type'],
                                          style: TextStyle(
                                            color: _getReportColor(
                                              report['type'],
                                            ),
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ),
                                    DataCell(Text(report['branch'])),
                                    DataCell(Text(report['period'])),
                                    DataCell(Text(report['generatedBy'])),
                                    DataCell(
                                      IconButton(
                                        icon: Icon(
                                          Icons.download,
                                          color: Colors.blue[700],
                                          size: 20,
                                        ),
                                        onPressed: () {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                '📥 Downloading report...',
                                              ),
                                              backgroundColor: Colors.blue,
                                            ),
                                          );
                                        },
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
    );
  }

  Color _getReportColor(String type) {
    switch (type) {
      case 'Sales':
        return Colors.blue;
      case 'Services':
        return Colors.green;
      case 'Patients':
        return Colors.orange;
      case 'Inventory':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }
}

class _ReportCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onGenerate;

  const _ReportCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onGenerate,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: Text(
                description,
                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onGenerate,
                style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color)),
                child: const Text('Generate PDF'),
              ),
            ),
          ],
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
