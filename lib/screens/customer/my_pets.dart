import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/pet_model.dart';
import 'package:vet_vision/util/constant.dart';

class MyPets extends StatefulWidget {
  const MyPets({super.key});

  @override
  State<MyPets> createState() => _MyPetsState();
}

class _MyPetsState extends State<MyPets> {
  final FirestoreService _firestore = FirestoreService();
  List<PetModel> _pets = [];
  bool _loading = true;
  String _errorMessage = '';
  String _userId = '';

  @override
  void initState() {
    super.initState();
    _loadPets();
  }

  Future<void> _loadPets() async {
    setState(() {
      _loading = true;
      _pets = [];
      _errorMessage = '';
    });

    try {
      final authProvider = Provider.of<VetAuthProvider>(context, listen: false);
      final user = authProvider.currentUser;
      final authUid = authProvider.userId; // Firebase Auth UID

      print('🔍 Auth UID: $authUid');
      print('🔍 User email: ${user?.email}');

      if (authUid == null || authUid.isEmpty) {
        setState(() {
          _errorMessage = 'Please login to view your pets';
          _loading = false;
        });
        return;
      }

      // ✅ FIRST: Try to get the user document to find the old ID
      String oldUserId = authUid; // Default to Auth UID
      try {
        final userDoc = await _firestore.users.doc(authUid).get();
        if (userDoc.exists) {
          // User document exists with Auth UID as ID
          oldUserId = authUid;
          print('✅ User found with Auth UID: $authUid');
        } else {
          // User might have old ID (U005, etc.) – find by email
          final userEmail = user?.email;
          if (userEmail != null && userEmail.isNotEmpty) {
            final querySnapshot = await _firestore.users
                .where('email', isEqualTo: userEmail)
                .get();
            if (querySnapshot.docs.isNotEmpty) {
              oldUserId = querySnapshot.docs.first.id;
              print('✅ Found old user ID by email: $oldUserId');
            } else {
              // Try to find by username
              final username = user?.username;
              if (username != null && username.isNotEmpty) {
                final usernameQuery = await _firestore.users
                    .where('username', isEqualTo: username)
                    .get();
                if (usernameQuery.docs.isNotEmpty) {
                  oldUserId = usernameQuery.docs.first.id;
                  print('✅ Found old user ID by username: $oldUserId');
                }
              }
            }
          }
        }
      } catch (e) {
        print('⚠️ Error finding user: $e');
        // If we can't find the user by Auth UID, try by email directly
        final userEmail = user?.email;
        if (userEmail != null && userEmail.isNotEmpty) {
          final querySnapshot = await _firestore.users
              .where('email', isEqualTo: userEmail)
              .get();
          if (querySnapshot.docs.isNotEmpty) {
            oldUserId = querySnapshot.docs.first.id;
            print('✅ Found user ID by email (fallback): $oldUserId');
          }
        }
      }

      _userId = oldUserId;
      print('🔍 Final user ID used for query: $oldUserId');

      // ✅ Query pets by ownerId
      // Try both the old ID and Auth UID
      List<PetModel> allPets = [];

      // First try with the old user ID
      try {
        final snapshot1 = await _firestore.pets
            .where('ownerId', isEqualTo: oldUserId)
            .get();
        allPets.addAll(
          snapshot1.docs
              .map(
                (doc) => PetModel.fromMap(
                  doc.id,
                  doc.data() as Map<String, dynamic>,
                ),
              )
              .toList(),
        );
        print('✅ Found ${snapshot1.docs.length} pets with ownerId: $oldUserId');
      } catch (e) {
        print('⚠️ Error querying pets with ID: $oldUserId');
      }

      // Also try with Auth UID (if different from old ID)
      if (oldUserId != authUid) {
        try {
          final snapshot2 = await _firestore.pets
              .where('ownerId', isEqualTo: authUid)
              .get();
          allPets.addAll(
            snapshot2.docs
                .map(
                  (doc) => PetModel.fromMap(
                    doc.id,
                    doc.data() as Map<String, dynamic>,
                  ),
                )
                .toList(),
          );
          print('✅ Found ${snapshot2.docs.length} pets with ownerId: $authUid');
        } catch (e) {
          print('⚠️ Error querying pets with Auth UID: $authUid');
        }
      }

      // Remove duplicates (if same pet found by both queries)
      final seen = <String>{};
      _pets = allPets.where((pet) {
        final key = pet.petId;
        if (seen.contains(key)) {
          return false;
        }
        seen.add(key);
        return true;
      }).toList();

      setState(() {
        _loading = false;
      });
    } catch (e) {
      print('❌ Error loading pets: $e');
      setState(() {
        _errorMessage = 'Error loading pets: $e';
        _pets = [];
        _loading = false;
      });
    }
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
        title: const Text(
          'My Pets',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
            onPressed: _loadPets,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: AppColors.primary),
                  SizedBox(height: 16),
                  Text('Loading your pets...'),
                ],
              ),
            )
          : _errorMessage.isNotEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: AppColors.dangerBg,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage,
                      style: const TextStyle(color: AppColors.danger),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadPets,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : _pets.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.pets_rounded, size: 56, color: AppColors.primary),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'No pets registered',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Please contact your clinic to add your pets.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _loadPets,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _pets.length,
                itemBuilder: (context, index) {
                  final pet = _pets[index];
                  final age = pet.birthDate != null
                      ? DateTime.now().difference(pet.birthDate!).inDays ~/ 365
                      : null;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: AppColors.cardWhite,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Viewing records for ${pet.petName}'),
                              backgroundColor: AppColors.primary,
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [AppColors.primary, AppColors.primaryDark],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  pet.species.toLowerCase() == 'cat'
                                      ? Icons.pets
                                      : Icons.pets,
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
                                      pet.petName,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        _PetTag(label: pet.species),
                                        _PetTag(label: pet.breed),
                                        if (age != null)
                                          _PetTag(label: '$age yr${age > 1 ? 's' : ''}'),
                                        _PetTag(label: '${pet.weight} kg'),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class _PetTag extends StatelessWidget {
  final String label;
  const _PetTag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.bgCanvas,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
      ),
    );
  }
}
