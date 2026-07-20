import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/screens/staff/staff_overview.dart';
import 'package:vet_vision/screens/staff/sales_entry.dart';
import 'package:vet_vision/screens/staff/staff_inventory.dart';
import 'package:vet_vision/screens/staff/staff_patients.dart';
import 'package:vet_vision/screens/shared/notification_bell.dart';
import 'package:vet_vision/util/constant.dart';

class StaffDashboard extends StatefulWidget {
  const StaffDashboard({super.key});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<VetAuthProvider>(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 800;

    final branchId = authProvider.branchId ?? '';
    final branchName = branchId == 'BR001'
        ? 'Ibaan'
        : (branchId == 'BR002' ? 'San Jose' : 'Unknown');

    final screens = [
      StaffOverview(branchId: branchId, branchName: branchName),
      SalesEntry(branchId: branchId),
      StaffInventory(branchId: branchId),
      StaffPatients(branchId: branchId),
    ];

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      drawer: isDesktop
          ? null
          : Drawer(child: _buildSidebar(context, branchName)),
      body: Column(
        children: [
          _buildTopBar(context, authProvider, isDesktop),
          Expanded(
            child: Row(
              children: [
                if (isDesktop)
                  Container(
                    width: 240,
                    decoration: const BoxDecoration(
                      color: AppColors.cardWhite,
                      border: Border(right: BorderSide(color: AppColors.border)),
                    ),
                    child: _buildSidebar(context, branchName),
                  ),
                Expanded(
                  child: Container(
                    color: AppColors.bgCanvas,
                    child: screens[_selectedIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    VetAuthProvider authProvider,
    bool isDesktop,
  ) {
    final user = authProvider.currentUser;
    final f = (user?.firstName ?? '').trim();
    final l = (user?.lastName ?? '').trim();
    final rawInitials =
        '${f.isNotEmpty ? f[0] : ''}${l.isNotEmpty ? l[0] : ''}'.toUpperCase();
    final initials = rawInitials.isNotEmpty ? rawInitials : 'S';

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        color: AppColors.cardWhite,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (!isDesktop)
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu, color: AppColors.textPrimary),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          const Spacer(),
          const NotificationBell(),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary,
            child: Text(
              initials,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(BuildContext context, String branchName) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          height: 72,
          alignment: Alignment.centerLeft,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.pets, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Vet Vision',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '$branchName · Staff',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildSidebarTile(Icons.dashboard_outlined, 'Dashboard', 0),
        _buildSidebarTile(Icons.point_of_sale_outlined, 'Sales entry', 1),
        _buildSidebarTile(Icons.inventory_2_outlined, 'Inventory', 2),
        _buildSidebarTile(Icons.pets, 'Patients', 3),
        const SizedBox(height: 12),
        const Divider(color: AppColors.border, height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: _buildSidebarTile(Icons.logout, 'Log out', -1, isLogout: true),
        ),
      ],
    );
  }

  Widget _buildSidebarTile(
    IconData icon,
    String title,
    int index, {
    bool isLogout = false,
  }) {
    final authProvider = Provider.of<VetAuthProvider>(context);
    final isSelected = !isLogout && _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: () {
          if (isLogout) {
            authProvider.signOut();
            Navigator.pushReplacementNamed(context, '/login');
          } else {
            _onItemTapped(index);
          }
        },
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                icon,
                color: isLogout
                    ? AppColors.danger
                    : (isSelected ? Colors.white : AppColors.textSecondary),
                size: 20,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: isLogout
                        ? AppColors.danger
                        : (isSelected ? Colors.white : AppColors.textPrimary),
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
