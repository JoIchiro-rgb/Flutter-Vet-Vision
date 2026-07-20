import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/pet_model.dart';
import 'package:vet_vision/models/medical_record_model.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:vet_vision/screens/admin/add_pet.dart';
import 'package:vet_vision/services/notification_service.dart';
import 'package:vet_vision/util/constant.dart';

class Patients extends StatefulWidget {
  const Patients({super.key});

  @override
  State<Patients> createState() => _PatientsState();
}

class _PatientsState extends State<Patients> {
  final FirestoreService _firestore = FirestoreService();
  final NotificationService _notificationService = NotificationService();
  bool _loading = true;
  String _errorMessage = '';
  String _searchQuery = '';
  List<Map<String, dynamic>> _patients = [];
  int _activeThisMonth = 0;
  int _totalPatients = 0;
  bool _isDeleting = false;
  bool _isSendingNotification = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _errorMessage = '';
      _patients = [];
      _totalPatients = 0;
      _activeThisMonth = 0;
    });
    try {
      // 1. Fetch all pets
      final petsSnapshot = await _firestore.pets.get();
      print('📋 Found ${petsSnapshot.docs.length} pets');

      // 2. Fetch all users
      final usersSnapshot = await _firestore.users.get();
      final Map<String, String> usersMap = {};
      for (var doc in usersSnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final firstName = data['firstName'] as String? ?? '';
        final lastName = data['lastName'] as String? ?? '';
        usersMap[doc.id] = '$firstName $lastName'.trim();
      }
      print('👥 Found ${usersMap.length} users');

      // 3. Fetch all medical records
      final recordsSnapshot = await _firestore.medicalRecords.get();
      print('📋 Found ${recordsSnapshot.docs.length} medical records');

      // 4. Build maps from medical records
      final Map<String, String> petBranchMap = {};
      final Map<String, List<MedicalRecordModel>> recordsByPet = {};
      final Map<String, Map<String, dynamic>> petLatestRecord = {};

      for (var doc in recordsSnapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final record = MedicalRecordModel.fromMap(doc.id, data);

          // ✅ Store branch
          final branchId = data['branchId'] as String? ?? 'Unknown';
          if (!petBranchMap.containsKey(record.petId)) {
            petBranchMap[record.petId] = branchId;
          }

          // ✅ Group records by pet
          recordsByPet.putIfAbsent(record.petId, () => []).add(record);

          // ✅ Store the latest record for each pet (most recent visit)
          if (!petLatestRecord.containsKey(record.petId)) {
            petLatestRecord[record.petId] = {
              'diagnosis': record.diagnosis,
              'treatment': record.treatment,
              'prescription': record.prescription ?? 'None',
              'remarks': record.remarks ?? 'None',
              'visitDate': record.visitDate,
            };
          } else {
            // Update if this record is newer
            final existingDate =
                petLatestRecord[record.petId]!['visitDate'] as DateTime;
            if (record.visitDate.isAfter(existingDate)) {
              petLatestRecord[record.petId] = {
                'diagnosis': record.diagnosis,
                'treatment': record.treatment,
                'prescription': record.prescription ?? 'None',
                'remarks': record.remarks ?? 'None',
                'visitDate': record.visitDate,
              };
            }
          }
        } catch (e) {
          print('⚠️ Error parsing medical record: $e');
        }
      }

      final now = DateTime.now();
      final currentMonth = now.month;
      final currentYear = now.year;
      int activeCount = 0;

      final List<Map<String, dynamic>> tempList = [];

      if (petsSnapshot.docs.isNotEmpty) {
        for (var doc in petsSnapshot.docs) {
          try {
            final petData = doc.data() as Map<String, dynamic>;
            final pet = PetModel.fromMap(doc.id, petData);

            final records = recordsByPet[pet.petId] ?? [];
            final visitCount = records.length;
            final lastVisit = records.isNotEmpty
                ? records.last.visitDate
                : null;

            final hasVisitThisMonth = records.any(
              (r) =>
                  r.visitDate.month == currentMonth &&
                  r.visitDate.year == currentYear,
            );
            if (hasVisitThisMonth) activeCount++;

            final status = visitCount > 0 ? 'Active' : 'New';
            final branchId = petBranchMap[pet.petId] ?? 'Unknown';
            final branchDisplay = branchId;
            final ownerName = usersMap[pet.ownerId] ?? 'Unknown Owner';

            // ✅ Get the latest medical record details
            final latestRecord = petLatestRecord[pet.petId];
            final diagnosis = latestRecord?['diagnosis'] ?? 'No record';
            final treatment = latestRecord?['treatment'] ?? 'No record';
            final prescription = latestRecord?['prescription'] ?? 'No record';
            final remarks = latestRecord?['remarks'] ?? 'No record';

            tempList.add({
              'petId': pet.petId,
              'ownerId': pet.ownerId,
              'name': pet.petName,
              'owner': ownerName,
              'species': pet.species,
              'breed': pet.breed,
              'branch': branchDisplay,
              'branchId': branchId,
              'lastVisit': lastVisit != null
                  ? DateFormat('M/d/yyyy').format(lastVisit)
                  : 'N/A',
              'visits': visitCount,
              'status': status,
              'diagnosis': diagnosis,
              'treatment': treatment,
              'prescription': prescription,
              'remarks': remarks,
              'birthDate': pet.birthDate,
              'weight': pet.weight,
            });
          } catch (e) {
            print('⚠️ Error parsing pet: ${doc.id} – $e');
          }
        }
      }

      setState(() {
        _patients = tempList;
        _totalPatients = tempList.length;
        _activeThisMonth = activeCount;
        _loading = false;
        _errorMessage = '';
      });
    } catch (e) {
      print('❌ Error loading patients: $e');
      setState(() {
        _loading = false;
        _errorMessage = 'Error loading data: $e';
        _patients = [];
        _totalPatients = 0;
        _activeThisMonth = 0;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredPatients {
    if (_patients.isEmpty) return [];
    if (_searchQuery.isEmpty) return _patients;
    return _patients.where((p) {
      final name = (p['name'] ?? '').toLowerCase();
      final owner = (p['owner'] ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || owner.contains(query);
    }).toList();
  }

  // ✅ Send push notification to customer
  Future<void> _sendNotificationToCustomer(Map<String, dynamic> patient) async {
    final customerId = patient['ownerId'];
    final petName = patient['name'] ?? 'Unknown';
    final diagnosis = patient['diagnosis'] ?? 'No diagnosis';
    final treatment = patient['treatment'] ?? 'No treatment';
    final prescription = patient['prescription'] ?? 'No prescription';

    setState(() => _isSendingNotification = true);

    try {
      // Send notification
      await _notificationService.sendNotification(
        userId: customerId,
        title: '🩺 Medical Update for ${petName}',
        body:
            'Diagnosis: $diagnosis\nTreatment: $treatment\nPrescription: $prescription',
        type: 'medical_update',
        data: {
          'petId': patient['petId'],
          'petName': petName,
          'diagnosis': diagnosis,
          'treatment': treatment,
          'prescription': prescription,
        },
      );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '✅ Notification sent to ${patient['owner']} about $petName!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Failed to send notification: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isSendingNotification = false);
    }
  }

  Future<void> _deletePatient(String petId, String petName) async {
    if (petId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invalid pet ID'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
            SizedBox(width: 12),
            Text(
              'Delete Patient',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete this patient?',
              style: TextStyle(fontSize: 16, color: Colors.grey[800]),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🐾 $petName',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'This will also delete all medical records associated with this pet.',
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '⚠️ This action cannot be undone!',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isDeleting = true);

    try {
      final recordsSnapshot = await _firestore.medicalRecords
          .where('petId', isEqualTo: petId)
          .get();

      for (var doc in recordsSnapshot.docs) {
        await _firestore.deleteMedicalRecord(doc.id);
      }

      await _firestore.deletePet(petId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Patient deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting patient: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredPatients = _filteredPatients;

    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text(
                            'Patient records',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          _PlainDropdown(label: 'All Branches'),
                        ],
                      ),
                      const SizedBox(height: 16),

                      if (_errorMessage.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.dangerBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _errorMessage,
                            style: const TextStyle(color: AppColors.danger),
                          ),
                        ),

                      // KPI Cards
                      Row(
                        children: [
                          _PatientStat(
                            'Total patients',
                            _totalPatients.toString(),
                            AppColors.info,
                          ),
                          const SizedBox(width: 12),
                          _PatientStat(
                            'Active this month',
                            _activeThisMonth.toString(),
                            AppColors.success,
                          ),
                          const SizedBox(width: 12),
                          const _PatientStat('Follow-up needed', '4', AppColors.danger),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Search + Filter + New row
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: 'search patient or owner',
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
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AddPetScreen(),
                                ),
                              ).then((_) => _loadData());
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New'),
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
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Table
                      if (filteredPatients.isEmpty)
                        Expanded(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.pets,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchQuery.isNotEmpty
                                      ? 'No patients found matching "$_searchQuery"'
                                      : 'No patients registered yet.\nAdd a pet to get started.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Expanded(
                          child: Card(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  columnSpacing: 10,
                                  headingRowColor: MaterialStateProperty.all(
                                    Colors.grey[100],
                                  ),
                                  columns: const [
                                    DataColumn(label: Text('Patient')),
                                    DataColumn(label: Text('Owner')),
                                    DataColumn(label: Text('Species')),
                                    DataColumn(label: Text('Breed')),
                                    DataColumn(label: Text('Branch')),
                                    DataColumn(label: Text('Last visit')),
                                    DataColumn(label: Text('Visits')),
                                    DataColumn(label: Text('Status')),
                                    DataColumn(label: Text('Diagnosis')),
                                    DataColumn(label: Text('Treatment')),
                                    DataColumn(label: Text('Prescription')),
                                    DataColumn(label: Text('Remarks')),
                                    DataColumn(label: Text('Actions')),
                                  ],
                                  rows: filteredPatients.map((p) {
                                    final isActive = p['status'] == 'Active';
                                    final branch = p['branch'] ?? 'Unknown';
                                    final hasMedicalData =
                                        p['diagnosis'] != 'No record';

                                    Color branchColor;
                                    Color branchBgColor;
                                    if (branch == 'BR001') {
                                      branchColor = Colors.blue[700]!;
                                      branchBgColor = Colors.blue[50]!;
                                    } else if (branch == 'BR002') {
                                      branchColor = Colors.green[700]!;
                                      branchBgColor = Colors.green[50]!;
                                    } else {
                                      branchColor = Colors.grey[600]!;
                                      branchBgColor = Colors.grey[100]!;
                                    }

                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          Text(
                                            p['name'] ?? '',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        DataCell(Text(p['owner'] ?? '')),
                                        DataCell(Text(p['species'] ?? '')),
                                        DataCell(Text(p['breed'] ?? '')),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: branchBgColor,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              branch,
                                              style: TextStyle(
                                                color: branchColor,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(Text(p['lastVisit'] ?? 'N/A')),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.blue[50],
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              '${p['visits'] ?? 0}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue[700],
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isActive
                                                  ? Colors.green[100]
                                                  : Colors.orange[100],
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              p['status'] ?? 'New',
                                              style: TextStyle(
                                                color: isActive
                                                    ? Colors.green[800]
                                                    : Colors.orange[800],
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: hasMedicalData
                                                  ? Colors.blue[50]
                                                  : Colors.grey[100],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              p['diagnosis'] ?? 'N/A',
                                              style: TextStyle(
                                                color: hasMedicalData
                                                    ? Colors.blue[700]
                                                    : Colors.grey[500],
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: hasMedicalData
                                                  ? Colors.green[50]
                                                  : Colors.grey[100],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              p['treatment'] ?? 'N/A',
                                              style: TextStyle(
                                                color: hasMedicalData
                                                    ? Colors.green[700]
                                                    : Colors.grey[500],
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: hasMedicalData
                                                  ? Colors.purple[50]
                                                  : Colors.grey[100],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              p['prescription'] ?? 'None',
                                              style: TextStyle(
                                                color: hasMedicalData
                                                    ? Colors.purple[700]
                                                    : Colors.grey[500],
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: hasMedicalData
                                                  ? Colors.orange[50]
                                                  : Colors.grey[100],
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              p['remarks'] ?? 'None',
                                              style: TextStyle(
                                                color: hasMedicalData
                                                    ? Colors.orange[700]
                                                    : Colors.grey[500],
                                                fontSize: 11,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataCell(
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // ✅ Push Notification Button
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.notifications_active,
                                                  color: Colors.blue,
                                                  size: 18,
                                                ),
                                                onPressed:
                                                    _isSendingNotification
                                                    ? null
                                                    : () =>
                                                          _sendNotificationToCustomer(
                                                            p,
                                                          ),
                                                tooltip:
                                                    'Send Notification to Owner',
                                              ),
                                              // ✅ Delete Button
                                              PopupMenuButton<String>(
                                                icon: const Icon(
                                                  Icons.more_vert,
                                                  size: 18,
                                                ),
                                                color: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                onSelected: (value) {
                                                  if (value == 'delete') {
                                                    _deletePatient(
                                                      p['petId'] ?? '',
                                                      p['name'] ?? 'Unknown',
                                                    );
                                                  }
                                                },
                                                itemBuilder: (context) => [
                                                  const PopupMenuItem(
                                                    value: 'delete',
                                                    child: Row(
                                                      children: [
                                                        Icon(
                                                          Icons.delete_outline,
                                                          color: Colors.red,
                                                          size: 20,
                                                        ),
                                                        SizedBox(width: 12),
                                                        Text(
                                                          'Delete Patient',
                                                          style: TextStyle(
                                                            color: Colors.red,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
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
                    ],
                  ),
                  if (_isDeleting || _isSendingNotification)
                    Container(
                      color: Colors.black.withOpacity(0.3),
                      child: Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text(
                                  _isDeleting
                                      ? 'Deleting patient...'
                                      : 'Sending notification...',
                                ),
                              ],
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

class _PatientStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _PatientStat(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
