import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../welcome_screen.dart';
import 'admin_dashboard_screen.dart';
import 'participants_screen.dart';
import 'dataset_screen.dart';
import 'recording_screen.dart';
import 'model_screen.dart';
import 'devices_screen.dart';
import 'connection_screen.dart';
import 'architecture_screen.dart';
import 'admin_settings_screen.dart';

class AdminShell extends StatefulWidget {
  final int initialIndex;
  const AdminShell({super.key, this.initialIndex = 0});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _selectedIndex;

  final List<_AdminNavDestination> _destinations = const [
    _AdminNavDestination('Overview', Icons.dashboard_outlined, Icons.dashboard),
    _AdminNavDestination('Participants', Icons.people_outline, Icons.people),
    _AdminNavDestination('Datasets', Icons.folder_open_outlined, Icons.folder),
    _AdminNavDestination('Recording', Icons.mic_none_outlined, Icons.mic),
    _AdminNavDestination('AI Models', Icons.psychology_outlined, Icons.psychology),
    _AdminNavDestination('Hardware', Icons.memory_outlined, Icons.memory),
    _AdminNavDestination('Connection', Icons.bluetooth_outlined, Icons.bluetooth),
    _AdminNavDestination('Architecture', Icons.account_tree_outlined, Icons.account_tree),
    _AdminNavDestination('Settings', Icons.settings_outlined, Icons.settings),
  ];

  final List<Widget> _pages = const [
    AdminDashboardScreen(),
    ParticipantsScreen(),
    DatasetScreen(),
    RecordingScreen(),
    ModelScreen(),
    DevicesScreen(),
    ConnectionScreen(),
    ArchitectureScreen(),
    AdminSettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _onSelect(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 880;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.mainBackground,
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryElectricBlue, AppColors.cyanAccent],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text(
              'MyoVoice Admin',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryElectricBlue.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _destinations[_selectedIndex].label.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.cyanAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Switch Workspace to User Communication',
            icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.cyanAccent),
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (_) => false,
            ),
          ),
          IconButton(
            tooltip: 'Sign Out to Welcome',
            icon: const Icon(Icons.logout_rounded, color: AppColors.secondaryText),
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (_) => false,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: isDesktop
            ? Row(
                children: [
                  // Desktop Navigation Rail
                  NavigationRail(
                    backgroundColor: AppColors.cardBackground,
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: _onSelect,
                    labelType: NavigationRailLabelType.all,
                    indicatorColor: AppColors.primaryElectricBlue.withValues(alpha: 0.25),
                    selectedIconTheme: const IconThemeData(color: AppColors.cyanAccent),
                    unselectedIconTheme: const IconThemeData(color: AppColors.secondaryText),
                    selectedLabelTextStyle: const TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                    unselectedLabelTextStyle: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 11,
                    ),
                    destinations: _destinations.map((d) {
                      return NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: Text(d.label),
                      );
                    }).toList(),
                  ),
                  const VerticalDivider(width: 1, color: AppColors.borders),
                  // Preserved State Page Content
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: _pages,
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  // Mobile Horizontal Category Tab Bar
                  Container(
                    height: 48,
                    color: AppColors.mainBackground,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      itemCount: _destinations.length,
                      itemBuilder: (context, idx) {
                        final d = _destinations[idx];
                        final active = _selectedIndex == idx;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            avatar: Icon(
                              active ? d.selectedIcon : d.icon,
                              size: 16,
                              color: active ? AppColors.cyanAccent : AppColors.secondaryText,
                            ),
                            label: Text(d.label),
                            selected: active,
                            onSelected: (_) => _onSelect(idx),
                            selectedColor: AppColors.primaryElectricBlue.withValues(alpha: 0.25),
                            backgroundColor: AppColors.cardBackground,
                            side: BorderSide(
                              color: active ? AppColors.cyanAccent : AppColors.borders,
                            ),
                            labelStyle: TextStyle(
                              color: active ? AppColors.cyanAccent : AppColors.secondaryText,
                              fontSize: 12,
                              fontWeight: active ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.borders),
                  // Preserved State Page Content
                  Expanded(
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: _pages,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _AdminNavDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _AdminNavDestination(this.label, this.icon, this.selectedIcon);
}
