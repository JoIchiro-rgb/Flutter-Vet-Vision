import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vet_vision/util/constant.dart';

class SystemSettings extends StatefulWidget {
  const SystemSettings({super.key});

  @override
  State<SystemSettings> createState() => _SystemSettingsState();
}

class _SystemSettingsState extends State<SystemSettings> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = false;

  // KPI Thresholds
  int _lowStockThreshold = 20;
  int _highDemandThreshold = 100;
  int _loyalCustomerVisits = 8;

  // Forecast Parameters
  int _movingAverageWindow = 3;
  int _forecastHorizon = 1;
  String _defaultForecastBranch = 'All Branches';

  // Notifications & Backup
  bool _lowStockEmailAlerts = true;
  bool _followUpReminders = true;
  bool _autoDailyBackup = true;

  final List<String> _branches = ['All Branches', 'Ibaan', 'San Jose'];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    try {
      final doc = await _firestore
          .collection('settings')
          .doc('system_settings')
          .get();

      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _lowStockThreshold = data['lowStockThreshold'] ?? 20;
          _highDemandThreshold = data['highDemandThreshold'] ?? 100;
          _loyalCustomerVisits = data['loyalCustomerVisits'] ?? 8;
          _movingAverageWindow = data['movingAverageWindow'] ?? 3;
          _forecastHorizon = data['forecastHorizon'] ?? 1;
          _defaultForecastBranch =
              data['defaultForecastBranch'] ?? 'All Branches';
          _lowStockEmailAlerts = data['lowStockEmailAlerts'] ?? true;
          _followUpReminders = data['followUpReminders'] ?? true;
          _autoDailyBackup = data['autoDailyBackup'] ?? true;
        });
      }
    } catch (e) {
      print('Error loading settings: $e');
    }
    setState(() => _isLoading = false);
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    try {
      await _firestore.collection('settings').doc('system_settings').set({
        'lowStockThreshold': _lowStockThreshold,
        'highDemandThreshold': _highDemandThreshold,
        'loyalCustomerVisits': _loyalCustomerVisits,
        'movingAverageWindow': _movingAverageWindow,
        'forecastHorizon': _forecastHorizon,
        'defaultForecastBranch': _defaultForecastBranch,
        'lowStockEmailAlerts': _lowStockEmailAlerts,
        'followUpReminders': _followUpReminders,
        'autoDailyBackup': _autoDailyBackup,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving settings: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
    setState(() => _isLoading = false);
  }

  void _showEditDialog({
    required String title,
    required String subtitle,
    required dynamic currentValue,
    required Function(dynamic) onSave,
    bool isNumber = false,
    bool isBranch = false,
    bool isBoolean = false,
  }) {
    final TextEditingController controller = TextEditingController();
    String? selectedValue;

    // Set initial values
    if (currentValue is String && !isBranch) {
      controller.text = currentValue;
    } else if (currentValue is int) {
      controller.text = currentValue.toString();
    } else if (isBranch && currentValue is String) {
      selectedValue = currentValue;
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: TextStyle(color: Colors.grey[600], fontSize: 14),
                ),
                const SizedBox(height: 16),
                if (isBoolean)
                  SwitchListTile(
                    value: currentValue as bool? ?? false,
                    onChanged: (value) {
                      setDialogState(() {
                        // We'll update through the onSave callback
                      });
                      onSave(value);
                      Navigator.pop(context);
                    },
                    title: Text(currentValue == true ? 'Enabled' : 'Disabled'),
                    activeColor: Colors.blue,
                    contentPadding: EdgeInsets.zero,
                  )
                else if (isBranch)
                  DropdownButtonFormField<String>(
                    value: selectedValue ?? (currentValue as String?),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: _branches.map((branch) {
                      return DropdownMenuItem(
                        value: branch,
                        child: Text(branch),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setDialogState(() => selectedValue = value);
                    },
                  )
                else
                  TextFormField(
                    controller: controller,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    keyboardType: isNumber
                        ? TextInputType.number
                        : TextInputType.text,
                    autofocus: true,
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (isBoolean) {
                    // Already handled above
                    return;
                  } else if (isBranch) {
                    if (selectedValue != null && selectedValue!.isNotEmpty) {
                      onSave(selectedValue);
                      Navigator.pop(context);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Please select a branch'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } else {
                    if (isNumber) {
                      final value = int.tryParse(controller.text);
                      if (value != null && value > 0) {
                        onSave(value);
                        Navigator.pop(context);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Please enter a valid positive number',
                            ),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    } else {
                      if (controller.text.isNotEmpty) {
                        onSave(controller.text);
                        Navigator.pop(context);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Please enter a value'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: _isLoading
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
                        'System settings',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _saveSettings,
                        icon: const Icon(Icons.save, size: 18),
                        label: const Text('Save All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 900;
                      final left = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionHeader('KPI thresholds'),
                          const SizedBox(height: 12),
                          _buildEditableCard(
                            title: 'Low stock alert thresholds',
                            subtitle: 'Flag item when stock falls below this quantity',
                            value: '$_lowStockThreshold',
                            icon: Icons.inventory_2_outlined,
                            color: AppColors.danger,
                            onTap: () => _showEditDialog(
                              title: 'Low Stock Threshold',
                              subtitle:
                                  'Set the minimum quantity before alert is triggered',
                              currentValue: _lowStockThreshold,
                              onSave: (value) =>
                                  setState(() => _lowStockThreshold = value),
                              isNumber: true,
                            ),
                          ),
                          _buildEditableCard(
                            title: 'High demand threshold',
                            subtitle: 'Mark service as high demand above this count',
                            value: '$_highDemandThreshold',
                            icon: Icons.trending_up,
                            color: AppColors.warning,
                            onTap: () => _showEditDialog(
                              title: 'High Demand Threshold',
                              subtitle:
                                  'Set the count above which a service is considered high demand',
                              currentValue: _highDemandThreshold,
                              onSave: (value) =>
                                  setState(() => _highDemandThreshold = value),
                              isNumber: true,
                            ),
                          ),
                          _buildEditableCard(
                            title: 'Loyal customer visit count',
                            subtitle:
                                'Auto-tag patient owner as loyal after this many visits',
                            value: '$_loyalCustomerVisits',
                            icon: Icons.people_outline,
                            color: AppColors.purple,
                            onTap: () => _showEditDialog(
                              title: 'Loyal Customer Visits',
                              subtitle:
                                  'Number of visits before a customer is tagged as loyal',
                              currentValue: _loyalCustomerVisits,
                              onSave: (value) =>
                                  setState(() => _loyalCustomerVisits = value),
                              isNumber: true,
                            ),
                          ),
                          const SizedBox(height: 24),

                          _buildSectionHeader('Forecast parameters'),
                          const SizedBox(height: 12),
                          _buildEditableCard(
                            title: 'Moving average window',
                            subtitle: 'Number of past months to average for forecast',
                            value: '$_movingAverageWindow',
                            icon: Icons.calendar_today_outlined,
                            color: AppColors.info,
                            onTap: () => _showEditDialog(
                              title: 'Moving Average Window',
                              subtitle:
                                  'Set how many past months to use for forecasting',
                              currentValue: _movingAverageWindow,
                              onSave: (value) =>
                                  setState(() => _movingAverageWindow = value),
                              isNumber: true,
                            ),
                          ),
                          _buildEditableCard(
                            title: 'Forecast horizon',
                            subtitle: 'How many months ahead to predict demand',
                            value: '$_forecastHorizon',
                            icon: Icons.timeline_outlined,
                            color: AppColors.primary,
                            onTap: () => _showEditDialog(
                              title: 'Forecast Horizon',
                              subtitle: 'Set how many months ahead to predict demand',
                              currentValue: _forecastHorizon,
                              onSave: (value) =>
                                  setState(() => _forecastHorizon = value),
                              isNumber: true,
                            ),
                          ),
                          _buildEditableCard(
                            title: 'Default forecast branch',
                            subtitle: 'Branch to show by default on forecast screen',
                            value: _defaultForecastBranch,
                            icon: Icons.store_outlined,
                            color: AppColors.success,
                            onTap: () => _showEditDialog(
                              title: 'Default Forecast Branch',
                              subtitle: 'Select which branch to show by default',
                              currentValue: _defaultForecastBranch,
                              onSave: (value) =>
                                  setState(() => _defaultForecastBranch = value),
                              isBranch: true,
                            ),
                          ),
                        ],
                      );

                      final right = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionHeader('Notifications & backup'),
                          const SizedBox(height: 12),
                          _buildSwitchCard(
                            title: 'Low stock email alerts',
                            subtitle: 'Send admin email when item hits threshold',
                            value: _lowStockEmailAlerts,
                            icon: Icons.email_outlined,
                            color: AppColors.info,
                            onChanged: (value) =>
                                setState(() => _lowStockEmailAlerts = value),
                          ),
                          _buildSwitchCard(
                            title: 'Follow-up reminders',
                            subtitle: 'Notify staff of patients due for follow-up',
                            value: _followUpReminders,
                            icon: Icons.notifications_outlined,
                            color: AppColors.warning,
                            onChanged: (value) =>
                                setState(() => _followUpReminders = value),
                          ),
                          _buildSwitchCard(
                            title: 'Auto daily backup',
                            subtitle: 'Automatically backup database at midnight',
                            value: _autoDailyBackup,
                            icon: Icons.backup_outlined,
                            color: AppColors.success,
                            onChanged: (value) =>
                                setState(() => _autoDailyBackup = value),
                          ),
                          const SizedBox(height: 12),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.save_alt, color: AppColors.primary, size: 22),
                                  ),
                                  const SizedBox(width: 14),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Manual backup & export',
                                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                                        ),
                                        Text(
                                          'Download full system data as CSV or JSON',
                                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  OutlinedButton(
                                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Export coming soon')),
                                    ),
                                    child: const Text('Export CSV'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Export coming soon')),
                                    ),
                                    child: const Text('Export JSON'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );

                      if (narrow) {
                        return Column(children: [left, const SizedBox(height: 24), right]);
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: left),
                          const SizedBox(width: 24),
                          Expanded(child: right),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: const Color(0xFF1A237E), width: 4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF1A237E),
          ),
        ),
      ),
    );
  }

  Widget _buildEditableCard({
    required String title,
    required String subtitle,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Text(
                      value,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Colors.blue[700],
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.edit, color: Colors.blue[400], size: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required IconData icon,
    required Color color,
    required ValueChanged<bool> onChanged,
  }) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.blue,
            ),
          ],
        ),
      ),
    );
  }
}
