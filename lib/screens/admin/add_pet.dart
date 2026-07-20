import 'package:flutter/material.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/pet_model.dart';
import 'package:vet_vision/models/user_model.dart';

class AddPetScreen extends StatefulWidget {
  const AddPetScreen({super.key});

  @override
  State<AddPetScreen> createState() => _AddPetScreenState();
}

class _AddPetScreenState extends State<AddPetScreen> {
  final _formKey = GlobalKey<FormState>();
  final _petNameController = TextEditingController();
  final _speciesController = TextEditingController();
  final _breedController = TextEditingController();
  final _weightController = TextEditingController();
  DateTime? _birthDate;
  String? _selectedOwnerId;
  List<UserModel> _customers = [];
  bool _isLoading = true;
  bool _submitting = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final firestore = FirestoreService();
      final snapshot = await firestore.users
          .where('role', isEqualTo: 'customer')
          .get();

      print('📋 Found ${snapshot.docs.length} customers'); // Debug log

      setState(() {
        _customers = snapshot.docs
            .map(
              (doc) =>
                  UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
            )
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error loading customers: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = 'Error loading customers: $e';
      });
    }
  }

  void _resetForm() {
    _petNameController.clear();
    _speciesController.clear();
    _breedController.clear();
    _weightController.clear();
    setState(() {
      _selectedOwnerId = null;
      _birthDate = null;
    });
    _formKey.currentState?.reset();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedOwnerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select an owner')));
      return;
    }
    if (_birthDate == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select birth date')));
      return;
    }

    setState(() => _submitting = true);
    try {
      final firestore = FirestoreService();
      final newPet = PetModel(
        petId: firestore.pets.doc().id,
        ownerId: _selectedOwnerId!,
        petName: _petNameController.text.trim(),
        species: _speciesController.text.trim(),
        breed: _breedController.text.trim(),
        birthDate: _birthDate,
        weight: double.parse(_weightController.text.trim()),
      );
      await firestore.addPet(newPet);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pet added successfully!'),
          backgroundColor: Colors.green,
        ),
      );
      _resetForm();
      // Reload customers in case there are new ones
      _loadCustomers();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
    setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Pet')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Register New Pet',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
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

                      // ✅ Owner Dropdown - Fully Functional
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                          labelText: 'Owner',
                          border: OutlineInputBorder(),
                          hintText: 'Select Owner',
                        ),
                        value: _selectedOwnerId,
                        isExpanded: true,
                        items: [
                          // Add a "Select Owner" placeholder option
                          const DropdownMenuItem<String>(
                            value: null,
                            child: Text('Select Owner'),
                          ),
                          ..._customers.map((user) {
                            return DropdownMenuItem<String>(
                              value: user.userId,
                              child: Text(
                                '${user.firstName} ${user.lastName} (${user.email})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                        ],
                        onChanged: (value) {
                          setState(() {
                            _selectedOwnerId = value;
                          });
                          print('✅ Selected owner: $value'); // Debug log
                        },
                        validator: (value) {
                          if (value == null) {
                            return 'Please select an owner';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Display how many customers loaded (debug)
                      if (_customers.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            '${_customers.length} customers available',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),

                      TextFormField(
                        controller: _petNameController,
                        decoration: const InputDecoration(
                          labelText: 'Pet Name',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _speciesController,
                        decoration: const InputDecoration(
                          labelText: 'Species (e.g., Dog, Cat)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _breedController,
                        decoration: const InputDecoration(
                          labelText: 'Breed',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v!.isEmpty) return 'Required';
                          if (double.tryParse(v) == null) {
                            return 'Enter a valid number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // Date picker without ListTile
                      GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: DateTime.now().subtract(
                              const Duration(days: 365),
                            ),
                            firstDate: DateTime(2010),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setState(() => _birthDate = picked);
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 16,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey[400]!),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _birthDate == null
                                    ? 'Select Birth Date'
                                    : 'Birth Date: ${_birthDate!.toLocal().toString().split(' ')[0]}',
                                style: TextStyle(
                                  color: _birthDate == null
                                      ? Colors.grey[600]
                                      : Colors.black,
                                ),
                              ),
                              Icon(
                                Icons.calendar_today,
                                color: Colors.grey[600],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: _submitting
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton(
                                onPressed: _submit,
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  backgroundColor: Colors.green,
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text(
                                  'Add Pet',
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
