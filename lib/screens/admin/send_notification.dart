import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/services/notification_service.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/user_model.dart';

class SendNotificationScreen extends StatefulWidget {
  const SendNotificationScreen({super.key});

  @override
  State<SendNotificationScreen> createState() => _SendNotificationScreenState();
}

class _SendNotificationScreenState extends State<SendNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final NotificationService _notificationService = NotificationService();
  bool _isSending = false;
  String? _selectedUser;
  List<UserModel> _customers = [];
  bool _loadingUsers = true;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() => _loadingUsers = true);
    try {
      final firestore = FirestoreService();
      final snapshot = await firestore.users
          .where('role', isEqualTo: 'customer')
          .get();
      setState(() {
        _customers = snapshot.docs
            .map(
              (doc) =>
                  UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
            )
            .toList();
        _loadingUsers = false;
      });
    } catch (e) {
      setState(() => _loadingUsers = false);
      print('Error loading customers: $e');
    }
  }

  Future<void> _sendNotification() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a recipient')),
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      if (_selectedUser == 'all') {
        await _notificationService.sendToAllCustomers(
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          type: 'announcement',
        );
      } else {
        await _notificationService.sendNotification(
          userId: _selectedUser!,
          title: _titleController.text.trim(),
          body: _bodyController.text.trim(),
          type: 'announcement',
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Notification sent successfully!')),
      );
      _titleController.clear();
      _bodyController.clear();
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
    setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Send Notification')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                _loadingUsers
                    ? const CircularProgressIndicator()
                    : DropdownButtonFormField<String>(
                        hint: const Text('Select Recipient'),
                        initialValue: _selectedUser,
                        items: [
                          const DropdownMenuItem(
                            value: 'all',
                            child: Text('All Customers'),
                          ),
                          ..._customers.map((user) {
                            return DropdownMenuItem(
                              value: user.userId,
                              child: Text(
                                '${user.firstName} ${user.lastName} (${user.email})',
                              ),
                            );
                          }),
                        ],
                        onChanged: (val) => setState(() => _selectedUser = val),
                        validator: (v) =>
                            v == null ? 'Select a recipient' : null,
                        decoration: const InputDecoration(
                          labelText: 'Recipient',
                        ),
                      ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Title'),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _bodyController,
                  decoration: const InputDecoration(labelText: 'Message'),
                  maxLines: 4,
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 20),
                _isSending
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _sendNotification,
                        child: const Text('Send Notification'),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
