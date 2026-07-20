import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/screens/admin/dashboard_overview.dart';
import 'package:vet_vision/screens/admin/sales_analytics.dart';
import 'package:vet_vision/screens/admin/inventory_management.dart';
import 'package:vet_vision/screens/admin/forecasting.dart';
import 'package:vet_vision/screens/admin/reports.dart';
import 'package:vet_vision/screens/admin/patients.dart';
import 'package:vet_vision/screens/admin/user_management.dart';
import 'package:vet_vision/screens/admin/system_settings.dart';
import 'package:vet_vision/screens/admin/add_user.dart';
import 'package:vet_vision/screens/admin/add_pet.dart';
import 'package:vet_vision/screens/admin/send_notification.dart';
import 'package:vet_vision/screens/shared/notification_bell.dart';
import 'package:vet_vision/util/constant.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;

  final List<Widget> _screens = const [
    DashboardOverview(),
    SalesAnalytics(),
    InventoryManagement(),
    Forecasting(),
    Reports(),
    Patients(),
    UserManagement(),
    SystemSettings(),
    AddUserScreen(),
    AddPetScreen(),
    SendNotificationScreen(),
  ];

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

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      drawer: isDesktop ? null : Drawer(child: _buildSidebar(context)),
      body: Column(
        children: [
          _buildTopBar(context, authProvider, isDesktop),
          Expanded(
            child: Row(
              children: [
                if (isDesktop)
                  Container(
                    width: 250,
                    decoration: const BoxDecoration(
                      color: AppColors.cardWhite,
                      border: Border(
                        right: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: _buildSidebar(context),
                  ),
                Expanded(
                  child: Container(
                    color: AppColors.bgCanvas,
                    child: _screens[_selectedIndex],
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
    final initials = _initialsFor(user?.firstName, user?.lastName);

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
          IconButton(
            icon: const Icon(
              Icons.help_outline,
              color: AppColors.textSecondary,
            ),
            tooltip: 'Help',
            onPressed: () {},
          ),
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

  String _initialsFor(String? firstName, String? lastName) {
    final f = (firstName ?? '').trim();
    final l = (lastName ?? '').trim();
    final fi = f.isNotEmpty ? f[0] : '';
    final li = l.isNotEmpty ? l[0] : '';
    final initials = ('$fi$li').toUpperCase();
    return initials.isNotEmpty ? initials : 'A';
  }

  Widget _buildSidebar(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Container(
          height: 72,
          padding: const EdgeInsets.symmetric(horizontal: 20),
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
              const Text(
                'Vet Vision',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildSectionLabel('Main'),
        _buildSidebarTile(Icons.dashboard_outlined, 'Dashboard', 0),
        _buildSidebarTile(Icons.show_chart, 'Sales analytics', 1),
        _buildSidebarTile(Icons.inventory_2_outlined, 'Inventory', 2),
        _buildSidebarTile(Icons.schedule, 'Forecasting', 3),
        const SizedBox(height: 8),
        _buildSectionLabel('Reports'),
        _buildSidebarTile(Icons.bar_chart, 'Reports', 4),
        _buildSidebarTile(Icons.search, 'Patients', 5),
        const SizedBox(height: 8),
        _buildSectionLabel('Settings'),
        _buildSidebarTile(Icons.people_outline, 'User management', 6),
        _buildSidebarTile(Icons.settings_outlined, 'System settings', 7),
        const SizedBox(height: 8),
        _buildSectionLabel('Management'),
        _buildSidebarTile(Icons.person_add_alt, 'Add Staff/User', 8),
        _buildSidebarTile(Icons.pets, 'Add Pet', 9),
        _buildSidebarTile(Icons.notifications_active_outlined, 'Send Notification', 10),
        const SizedBox(height: 12),
        const Divider(color: AppColors.border, height: 1),
        Padding(
          padding: const EdgeInsets.all(12),
          child: _buildSidebarTile(Icons.logout, 'Log out', -1, isLogout: true),
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: AppColors.textMuted,
        ),
      ),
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
