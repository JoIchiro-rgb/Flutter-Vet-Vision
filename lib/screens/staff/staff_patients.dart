import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/pet_model.dart';
import 'package:vet_vision/models/medical_record_model.dart';
import 'package:vet_vision/services/notification_service.dart';
import 'package:vet_vision/util/constant.dart';

class StaffPatients extends StatefulWidget {
  final String branchId;

  const StaffPatients({super.key, required this.branchId});

  @override
  State<StaffPatients> createState() => _StaffPatientsState();
}

class _StaffPatientsState extends State<StaffPatients> {
  final FirestoreService _firestore = FirestoreService();
  final NotificationService _notificationService = NotificationService();
  bool _loading = true;
  String _errorMessage = '';
  String _searchQuery = '';
  List<Map<String, dynamic>> _patients = [];
  int _activeThisMonth = 0;
  int _totalPatients = 0;
  int _followUpNeeded = 0;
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
      _followUpNeeded = 0;
    });
    try {
      final branchId = widget.branchId;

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

      // 3. Fetch medical records for this branch
      final recordsSnapshot = await _firestore.medicalRecords
          .where('branchId', isEqualTo: branchId)
          .get();
      print(
        '📋 Found ${recordsSnapshot.docs.length} medical records for branch $branchId',
      );

      // 4. Build maps from medical records
      final Map<String, String> petBranchMap = {};
      final Map<String, List<MedicalRecordModel>> recordsByPet = {};
      final Map<String, Map<String, dynamic>> petLatestRecord = {};

      for (var doc in recordsSnapshot.docs) {
        try {
          final data = doc.data() as Map<String, dynamic>;
          final record = MedicalRecordModel.fromMap(doc.id, data);
          final petId = data['petId'] as String? ?? '';

          if (petId.isEmpty) continue;

          // Store branch
          final branchIdFromRecord = data['branchId'] as String? ?? 'Unknown';
          if (!petBranchMap.containsKey(petId)) {
            petBranchMap[petId] = branchIdFromRecord;
          }

          // Group records by pet
          recordsByPet.putIfAbsent(petId, () => []).add(record);

          // Store latest record
          if (!petLatestRecord.containsKey(petId)) {
            petLatestRecord[petId] = {
              'diagnosis': record.diagnosis,
              'treatment': record.treatment,
              'prescription': record.prescription ?? 'None',
              'remarks': record.remarks ?? 'None',
              'visitDate': record.visitDate,
            };
          } else {
            final existingDate =
                petLatestRecord[petId]!['visitDate'] as DateTime;
            if (record.visitDate.isAfter(existingDate)) {
              petLatestRecord[petId] = {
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
      int followUpCount = 0;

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

            // Determine status based on last visit
            String status;
            if (visitCount == 0) {
              status = 'New';
            } else if (lastVisit != null) {
              final daysSinceLastVisit = now.difference(lastVisit).inDays;
              if (daysSinceLastVisit > 30) {
                status = 'Follow-up';
                followUpCount++;
              } else {
                status = 'Active';
              }
            } else {
              status = 'New';
            }

            final branchIdFromRecord = petBranchMap[pet.petId] ?? 'Unknown';
            final ownerName = usersMap[pet.ownerId] ?? 'Unknown Owner';

            final latestRecord = petLatestRecord[pet.petId];
            final diagnosis = latestRecord?['diagnosis'] ?? 'No record';
            final treatment = latestRecord?['treatment'] ?? 'No record';
            final prescription = latestRecord?['prescription'] ?? 'No record';
            final remarks = latestRecord?['remarks'] ?? 'No record';

            // Get branch name
            String branchName = 'Unknown';
            if (widget.branchId == 'BR001') {
              branchName = 'Ibaan';
            } else if (widget.branchId == 'BR002') {
              branchName = 'San Jose';
            }

            tempList.add({
              'petId': pet.petId,
              'ownerId': pet.ownerId,
              'name': pet.petName,
              'owner': ownerName,
              'species': pet.species,
              'breed': pet.breed,
              'branch': branchName,
              'branchId': widget.branchId,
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
              'daysSinceLastVisit': lastVisit != null
                  ? now.difference(lastVisit).inDays
                  : null,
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
        _followUpNeeded = followUpCount;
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
        _followUpNeeded = 0;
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

  // ✅ Send push notification to customer (Same as Admin)
  Future<void> _sendNotificationToCustomer(Map<String, dynamic> patient) async {
    final customerId = patient['ownerId'];
    final petName = patient['name'] ?? 'Unknown';
    final diagnosis = patient['diagnosis'] ?? 'No diagnosis';
    final treatment = patient['treatment'] ?? 'No treatment';
    final prescription = patient['prescription'] ?? 'No prescription';

    setState(() => _isSendingNotification = true);

    try {
      await _notificationService.sendNotification(
        userId: customerId,
        title: '🩺 Medical Update for $petName',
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

  void _showMedicalDetails(Map<String, dynamic> patient) {
    final diagnosis = patient['diagnosis'] ?? 'No record';
    final treatment = patient['treatment'] ?? 'No record';
    final prescription = patient['prescription'] ?? 'No record';
    final remarks = patient['remarks'] ?? 'No record';
    final species = patient['species'] ?? 'Unknown';
    final breed = patient['breed'] ?? 'Unknown';
    final owner = patient['owner'] ?? 'Unknown';
    final daysSinceLastVisit = patient['daysSinceLastVisit'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      species.toLowerCase() == 'cat' ? Icons.pets : Icons.pets,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient['name'] ?? 'Unknown',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        Text(
                          '$species • $breed',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        Text(
                          'Owner: $owner',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'Weight: ${patient['weight']} kg',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                        if (daysSinceLastVisit != null)
                          Text(
                            'Days since last visit: $daysSinceLastVisit days',
                            style: TextStyle(
                              color: daysSinceLastVisit > 30
                                  ? Colors.red
                                  : Colors.green,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    'Visits',
                    '${patient['visits'] ?? 0}',
                    Colors.blue,
                  ),
                  _buildStatItem(
                    'Branch',
                    patient['branch'] ?? 'N/A',
                    Colors.green,
                  ),
                  _buildStatItem(
                    'Status',
                    patient['status'] ?? 'N/A',
                    patient['status'] == 'Follow-up'
                        ? Colors.red
                        : patient['status'] == 'Active'
                        ? Colors.green
                        : Colors.orange,
                  ),
                ],
              ),
              const Divider(height: 24),
              const Text(
                'Medical Details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    children: [
                      _buildDetailCard(
                        'Diagnosis',
                        diagnosis,
                        Colors.blue,
                        Icons.healing,
                      ),
                      const SizedBox(height: 8),
                      _buildDetailCard(
                        'Treatment',
                        treatment,
                        Colors.green,
                        Icons.medical_services,
                      ),
                      const SizedBox(height: 8),
                      _buildDetailCard(
                        'Prescription',
                        prescription,
                        Colors.purple,
                        Icons.medication,
                      ),
                      const SizedBox(height: 8),
                      if (remarks != 'No record' && remarks != 'None')
                        _buildDetailCard(
                          'Remarks',
                          remarks,
                          Colors.orange,
                          Icons.comment,
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildDetailCard(
    String label,
    String value,
    Color color,
    IconData icon,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredPatients = _filteredPatients;

    return Scaffold(
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Text(
                        'My Branch - ${widget.branchId == 'BR001' ? 'Ibaan' : 'San Jose'}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Viewing patients for ${widget.branchId == 'BR001' ? 'Ibaan' : 'San Jose'} branch',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                      const SizedBox(height: 16),

                      if (_errorMessage.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.red[50],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _errorMessage,
                            style: const TextStyle(color: Colors.red),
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
                          _PatientStat(
                            'Follow-up needed',
                            _followUpNeeded.toString(),
                            AppColors.danger,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Search Bar
                      TextField(
                        decoration: InputDecoration(
                          hintText: 'Search patient or owner...',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear),
                                  onPressed: () {
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onChanged: (query) {
                          setState(() => _searchQuery = query);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Table - Same as Admin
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
                                      : 'No patients registered for this branch.',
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
                                    final status = p['status'] ?? 'New';
                                    final hasMedicalData =
                                        p['diagnosis'] != 'No record';
                                    Color statusColor;
                                    if (status == 'Active') {
                                      statusColor = Colors.green;
                                    } else if (status == 'Follow-up') {
                                      statusColor = Colors.red;
                                    } else {
                                      statusColor = Colors.orange;
                                    }

                                    return DataRow(
                                      cells: [
                                        DataCell(
                                          InkWell(
                                            onTap: () => _showMedicalDetails(p),
                                            child: Row(
                                              children: [
                                                Text(
                                                  p['name'] ?? '',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Icon(
                                                  Icons.medical_information,
                                                  size: 16,
                                                  color: Colors.blue[400],
                                                ),
                                              ],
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
                                              color: Colors.blue[50],
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              p['branch'] ?? 'Unknown',
                                              style: TextStyle(
                                                color: Colors.blue[700],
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
                                              color: statusColor.withOpacity(
                                                0.15,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              status,
                                              style: TextStyle(
                                                color: statusColor,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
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
                                          // ✅ Only Notification Button (No Delete)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.notifications_active,
                                                  color: Colors.blue,
                                                  size: 20,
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
                  // Loading overlay for sending notification
                  if (_isSendingNotification)
                    Container(
                      color: Colors.black.withOpacity(0.3),
                      child: const Center(
                        child: Card(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text('Sending notification...'),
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
