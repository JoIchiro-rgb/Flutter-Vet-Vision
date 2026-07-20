import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:vet_vision/models/branch_model.dart';
import 'package:vet_vision/util/constant.dart';

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key});

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _contactNumberController = TextEditingController();
  String _selectedRole = 'staff';
  String? _selectedBranchId;
  String? _selectedGender;
  DateTime? _selectedBirthday;
  List<BranchModel> _branches = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    final firestore = FirestoreService();
    final snapshot = await firestore.branches.get();
    setState(() {
      _branches = snapshot.docs
          .map(
            (doc) =>
                BranchModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
          )
          .toList();
    });
  }

  void _resetForm() {
    _firstNameController.clear();
    _lastNameController.clear();
    _usernameController.clear();
    _emailController.clear();
    _passwordController.clear();
    _contactNumberController.clear();
    setState(() {
      _selectedRole = 'staff';
      _selectedBranchId = null;
      _selectedGender = null;
      _selectedBirthday = null;
    });
    _formKey.currentState?.reset();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBranchId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a branch')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<VetAuthProvider>(context, listen: false);
      final success = await authProvider.signUp(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        username: _usernameController.text.trim(),
        role: _selectedRole,
        branchId: _selectedBranchId,
      );

      if (success) {
        final currentUser = authProvider.currentUser;
        if (currentUser != null) {
          final firestore = FirestoreService();
          final updatedUser = UserModel(
            userId: currentUser.userId,
            branchId: _selectedBranchId,
            firstName: currentUser.firstName,
            lastName: currentUser.lastName,
            username: currentUser.username,
            email: currentUser.email,
            gender: _selectedGender,
            contactNumber: _contactNumberController.text.isNotEmpty
                ? _contactNumberController.text
                : null,
            birthday: _selectedBirthday,
            role: _selectedRole,
            status: 'active',
            createdAt: currentUser.createdAt,
          );
          await firestore.updateUser(updatedUser);
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User registered successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        _resetForm();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration failed. Try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Error registering user: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
    setState(() => _isLoading = false);
  }

  static const _labelStyle = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
  );

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: _labelStyle),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      appBar: AppBar(
        title: const Text('Create an admin account'),
        backgroundColor: AppColors.cardWhite,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 820),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(kCardRadius),
              border: Border.all(color: AppColors.border),
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.pets, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Text(
                        'Vet Vision',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Create an admin account',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Fill in all required fields to register a new user',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final narrow = constraints.maxWidth < 640;
                      final personal = _buildPersonalColumn();
                      final credentials = _buildCredentialsColumn();
                      if (narrow) {
                        return Column(
                          children: [
                            personal,
                            const SizedBox(height: 24),
                            credentials,
                          ],
                        );
                      }
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: personal),
                          const SizedBox(width: 32),
                          Expanded(child: credentials),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton(
                            onPressed: _submit,
                            child: const Text(
                              'Create admin account',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPersonalColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PERSONAL INFORMATION',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('First name'),
        TextFormField(
          controller: _firstNameController,
          decoration: const InputDecoration(hintText: 'e.g. Maria'),
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 14),
        _fieldLabel('Last name'),
        TextFormField(
          controller: _lastNameController,
          decoration: const InputDecoration(hintText: 'e.g. Santos'),
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 14),
        _fieldLabel('Gender'),
        DropdownButtonFormField<String>(
          initialValue: _selectedGender,
          hint: const Text('Select...'),
          items: const [
            DropdownMenuItem(value: 'Male', child: Text('Male')),
            DropdownMenuItem(value: 'Female', child: Text('Female')),
            DropdownMenuItem(value: 'Other', child: Text('Other')),
          ],
          onChanged: (val) => setState(() => _selectedGender = val),
        ),
        const SizedBox(height: 14),
        _fieldLabel('Contact number'),
        TextFormField(
          controller: _contactNumberController,
          decoration: const InputDecoration(hintText: 'e.g. 09171234567'),
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 14),
        _fieldLabel('Date of birth'),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.now().subtract(
                const Duration(days: 365 * 20),
              ),
              firstDate: DateTime(1950),
              lastDate: DateTime.now(),
            );
            if (picked != null) {
              setState(() => _selectedBirthday = picked);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.bgCanvas,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(kFieldRadius),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedBirthday == null
                      ? 'dd/mm/yyyy'
                      : _selectedBirthday!.toLocal().toString().split(' ')[0],
                  style: TextStyle(
                    fontSize: 14,
                    color: _selectedBirthday == null
                        ? AppColors.textMuted
                        : AppColors.textPrimary,
                  ),
                ),
                const Icon(Icons.calendar_today, size: 18, color: AppColors.textMuted),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _fieldLabel('Branch'),
        DropdownButtonFormField<String>(
          initialValue: _selectedBranchId,
          hint: const Text('Select Branch'),
          items: _branches.map((b) {
            return DropdownMenuItem(
              value: b.branchId,
              child: Text(b.branchName),
            );
          }).toList(),
          onChanged: (val) => setState(() => _selectedBranchId = val),
          validator: (v) => v == null ? 'Select a branch' : null,
        ),
      ],
    );
  }

  Widget _buildCredentialsColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ACCOUNT CREDENTIALS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 12),
        _fieldLabel('Email address'),
        TextFormField(
          controller: _emailController,
          decoration: const InputDecoration(hintText: 'e.g. maria.santos@ecovet.com'),
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 14),
        _fieldLabel('Username'),
        TextFormField(
          controller: _usernameController,
          decoration: const InputDecoration(hintText: 'e.g. maria_admin'),
          validator: (v) => v!.isEmpty ? 'Required' : null,
        ),
        const SizedBox(height: 14),
        _fieldLabel('Password'),
        TextFormField(
          controller: _passwordController,
          decoration: const InputDecoration(hintText: 'Create a strong password'),
          obscureText: true,
          validator: (v) => v!.length < 6 ? 'Min 6 chars' : null,
        ),
        const SizedBox(height: 14),
        _fieldLabel('Role'),
        DropdownButtonFormField<String>(
          initialValue: _selectedRole,
          items: const [
            DropdownMenuItem(value: 'admin', child: Text('Admin')),
            DropdownMenuItem(value: 'staff', child: Text('Staff')),
            DropdownMenuItem(value: 'customer', child: Text('Customer')),
          ],
          onChanged: (val) => setState(() => _selectedRole = val!),
        ),
      ],
    );
  }
}
