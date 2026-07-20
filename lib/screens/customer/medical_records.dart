import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/pet_model.dart';
import 'package:vet_vision/models/medical_record_model.dart';
import 'package:vet_vision/util/constant.dart';

class MedicalRecordsScreen extends StatefulWidget {
  final String? petId;
  const MedicalRecordsScreen({super.key, this.petId});

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  PetModel? _pet;
  List<MedicalRecordModel> _records = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final user = Provider.of<VetAuthProvider>(
        context,
        listen: false,
      ).currentUser;
      if (user == null) return;

      // Load pet data
      if (widget.petId != null) {
        _pet = await _firestore.getPet(widget.petId!);
      } else {
        // Load first pet
        final petsSnapshot = await _firestore.pets
            .where('ownerId', isEqualTo: user.userId)
            .get();
        if (petsSnapshot.docs.isNotEmpty) {
          _pet = PetModel.fromMap(
            petsSnapshot.docs.first.id,
            petsSnapshot.docs.first.data() as Map<String, dynamic>,
          );
        }
      }

      if (_pet != null) {
        final recordsSnapshot = await _firestore.medicalRecords
            .where('petId', isEqualTo: _pet!.petId)
            .get();
        _records = recordsSnapshot.docs
            .map(
              (doc) => MedicalRecordModel.fromMap(
                doc.id,
                doc.data() as Map<String, dynamic>,
              ),
            )
            .toList();
        _records.sort((a, b) => b.visitDate.compareTo(a.visitDate));
      }
    } catch (e) {
      print('Error loading medical records: $e');
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        backgroundColor: AppColors.cardWhite,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: AppColors.cardWhite,
        shape: const Border(bottom: BorderSide(color: AppColors.border)),
        title: Text(
          _pet != null
              ? '${_pet!.petName} - Medical Records'
              : 'Medical Records',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _pet == null
          ? const Center(child: Text('No pet found'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pet Info Card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.3),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.pets,
                            size: 30,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _pet!.petName,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                '${_pet!.species} - ${_pet!.breed}',
                                style: TextStyle(color: Colors.white.withOpacity(0.8)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Visit Summary
                  Row(
                    children: [
                      _buildSummaryCard(
                        'Last visit',
                        _records.isNotEmpty
                            ? DateFormat(
                                'MMM d',
                              ).format(_records.first.visitDate)
                            : 'N/A',
                        AppColors.info,
                      ),
                      const SizedBox(width: 12),
                      _buildSummaryCard(
                        'Total visits',
                        _records.length.toString(),
                        AppColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Vaccination Status
                  const Text(
                    'Vaccination status',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildStatusChip(
                        'Rabies vaccine',
                        'Up to date',
                        AppColors.success,
                      ),
                      const SizedBox(width: 12),
                      _buildStatusChip('Deworming', 'Due soon', AppColors.warning),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Visit History
                  const Text(
                    'Visit history',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _records.isEmpty
                      ? Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppColors.cardWhite,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Center(
                            child: Text(
                              'No medical records yet.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _records.length,
                          itemBuilder: (context, index) {
                            final record = _records[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: AppColors.cardWhite,
                                borderRadius: BorderRadius.circular(18),
                                border: const Border(
                                  left: BorderSide(color: AppColors.primary, width: 4),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            record.diagnosis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 16,
                                              color: AppColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.bgCanvas,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            DateFormat(
                                              'MMM d, y',
                                            ).format(record.visitDate),
                                            style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      record.treatment,
                                      style: const TextStyle(color: AppColors.textSecondary),
                                    ),
                                    if (record.prescription != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        '💊 ${record.prescription}',
                                        style: const TextStyle(
                                          color: AppColors.primaryDark,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                    if (record.remarks != null) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '📝 ${record.remarks}',
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildSummaryCard(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(String label, String status, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 2),
            Text(
              status,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
