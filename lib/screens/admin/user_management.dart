import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:vet_vision/screens/admin/add_user.dart';
import 'package:vet_vision/util/constant.dart';

class UserManagement extends StatefulWidget {
  const UserManagement({super.key});

  @override
  State<UserManagement> createState() => _UserManagementState();
}

class _UserManagementState extends State<UserManagement> {
  final FirestoreService _firestore = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _loading = true;
  List<Map<String, dynamic>> _users = [];
  bool _isDeleting = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final snapshot = await _firestore.users.get();
      final currentUserId = _auth.currentUser?.uid;

      setState(() {
        _users = snapshot.docs.map((doc) {
          final u = UserModel.fromMap(
            doc.id,
            doc.data() as Map<String, dynamic>,
          );
          final isCurrentUser = currentUserId == u.userId;
          return {
            'id': u.userId,
            'name': '${u.firstName} ${u.lastName}',
            'email': u.email,
            'branch': u.branchId ?? 'N/A',
            'role': u.role,
            'lastLogin': u.createdAt.toLocal().toString().split(' ')[0],
            'isCurrentUser': isCurrentUser,
          };
        }).toList();
        _loading = false;
      });
    } catch (e) {
      print('Error loading users: $e');
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredUsers {
    if (_searchQuery.isEmpty) return _users;
    return _users.where((u) {
      final name = (u['name'] ?? '').toLowerCase();
      final email = (u['email'] ?? '').toLowerCase();
      final query = _searchQuery.toLowerCase();
      return name.contains(query) || email.contains(query);
    }).toList();
  }

  Future<void> _deleteUser(
    String userId,
    String userName,
    String userEmail,
  ) async {
    if (_auth.currentUser?.uid == userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You cannot delete your own account!'),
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
              'Delete Account',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Are you sure you want to delete this user?',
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
                    '👤 $userName',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '📧 $userEmail',
                    style: TextStyle(color: Colors.grey[600]),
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
      await _firestore.deleteUser(userId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User deleted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error deleting user: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isDeleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = _filteredUsers;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'User management',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: 'search account',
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
                                  builder: (_) => const AddUserScreen(),
                                ),
                              ).then((_) => _loadData());
                            },
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('New'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // ✅ Scrollable Table
                      Expanded(
                        child: Card(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.vertical,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                columnSpacing: 12,
                                headingRowColor: MaterialStateProperty.all(
                                  Colors.grey[100],
                                ),
                                columns: const [
                                  DataColumn(label: Text('Name')),
                                  DataColumn(label: Text('Email')),
                                  DataColumn(label: Text('Branch')),
                                  DataColumn(label: Text('Role')),
                                  DataColumn(label: Text('Last login')),
                                  DataColumn(label: Text('Actions')),
                                ],
                                rows: filteredUsers.map((u) {
                                  final isCurrentUser =
                                      u['isCurrentUser'] ?? false;
                                  return DataRow(
                                    cells: [
                                      DataCell(
                                        Row(
                                          children: [
                                            _UserAvatar(name: u['name'] ?? ''),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(u['name'] ?? ''),
                                            ),
                                            if (isCurrentUser) ...[
                                              const SizedBox(width: 4),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: AppColors.infoBg,
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: const Text(
                                                  'You',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: AppColors.info,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      DataCell(Text(u['email'] ?? '')),
                                      DataCell(Text(u['branch'] ?? 'N/A')),
                                      DataCell(
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: u['role'] == 'Administrator'
                                                ? Colors.purple[100]
                                                : (u['role'] == 'staff' ||
                                                          u['role'] ==
                                                              'Employee'
                                                      ? Colors.blue[100]
                                                      : Colors.green[100]),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            u['role'] ?? 'Unknown',
                                            style: TextStyle(
                                              color:
                                                  u['role'] == 'Administrator'
                                                  ? Colors.purple[800]
                                                  : (u['role'] == 'staff' ||
                                                            u['role'] ==
                                                                'Employee'
                                                        ? Colors.blue[800]
                                                        : Colors.green[800]),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ),
                                      DataCell(Text(u['lastLogin'] ?? '')),
                                      DataCell(
                                        PopupMenuButton<String>(
                                          icon: const Icon(Icons.more_vert),
                                          color: Colors.white,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          onSelected: (value) {
                                            if (value == 'delete') {
                                              _deleteUser(
                                                u['id'] ?? '',
                                                u['name'] ?? 'Unknown',
                                                u['email'] ?? 'No email',
                                              );
                                            }
                                          },
                                          itemBuilder: (context) => [
                                            PopupMenuItem(
                                              value: 'delete',
                                              enabled: !isCurrentUser,
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.delete_outline,
                                                    color: isCurrentUser
                                                        ? Colors.grey[400]
                                                        : Colors.red,
                                                    size: 20,
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Text(
                                                    isCurrentUser
                                                        ? 'Cannot delete own account'
                                                        : 'Delete Account',
                                                    style: TextStyle(
                                                      color: isCurrentUser
                                                          ? Colors.grey[400]
                                                          : Colors.red,
                                                    ),
                                                  ),
                                                ],
                                              ),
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
                  // Loading overlay
                  if (_isDeleting)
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
                                Text('Deleting user...'),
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

class _UserAvatar extends StatelessWidget {
  final String name;
  const _UserAvatar({required this.name});

  static const _palette = [
    AppColors.primary,
    AppColors.info,
    AppColors.purple,
    AppColors.warning,
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initials = trimmed.isEmpty
        ? '?'
        : trimmed
            .split(RegExp(r'\s+'))
            .take(2)
            .map((s) => s.isNotEmpty ? s[0].toUpperCase() : '')
            .join();
    final color = _palette[trimmed.isEmpty ? 0 : trimmed.codeUnitAt(0) % _palette.length];
    return CircleAvatar(
      radius: 14,
      backgroundColor: color.withOpacity(0.15),
      child: Text(
        initials,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
