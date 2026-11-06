import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../welcome_screen.dart';
import 'user_home_screen.dart';
import 'communication_screen.dart';
import 'sensor_monitor_screen.dart';
import 'history_screen.dart';
import 'accessibility_settings_screen.dart';
import 'user_device_settings_screen.dart';

class UserShell extends StatefulWidget {
  final int initialIndex;
  const UserShell({super.key, this.initialIndex = 0});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  late int _selectedIndex;

  final List<_UserNavDestination> _destinations = const [
    _UserNavDestination('Home', Icons.home_outlined, Icons.home_rounded),
    _UserNavDestination('Speak', Icons.record_voice_over_outlined, Icons.record_voice_over_rounded),
    _UserNavDestination('Sensors', Icons.graphic_eq_outlined, Icons.graphic_eq_rounded),
    _UserNavDestination('History', Icons.history_outlined, Icons.history_rounded),
    _UserNavDestination('A11y', Icons.accessibility_new_outlined, Icons.accessibility_new_rounded),
    _UserNavDestination('Device', Icons.bluetooth_outlined, Icons.bluetooth_rounded),
  ];

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;

    _pages = [
      UserHomeScreen(onNavigateTab: _onSelect),
      const CommunicationScreen(),
      const SensorMonitorScreen(),
      const HistoryScreen(),
      const AccessibilitySettingsScreen(),
      const UserDeviceSettingsScreen(),
    ];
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
                  colors: [AppColors.cyanAccent, AppColors.primaryElectricBlue],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Text(
              'MyoVoice',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.cyanAccent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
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
            tooltip: 'Switch to Developer Admin Workspace',
            icon: const Icon(Icons.swap_horiz_rounded, color: AppColors.primaryElectricBlue),
            onPressed: () => Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const WelcomeScreen()),
              (_) => false,
            ),
          ),
          IconButton(
            tooltip: 'Exit to Welcome Screen',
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
                    indicatorColor: AppColors.cyanAccent.withValues(alpha: 0.2),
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
            : IndexedStack(
                index: _selectedIndex,
                children: _pages,
              ),
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              backgroundColor: AppColors.cardBackground,
              selectedIndex: _selectedIndex,
              indicatorColor: AppColors.cyanAccent.withValues(alpha: 0.2),
              onDestinationSelected: _onSelect,
              height: 68,
              destinations: _destinations.map((d) {
                return NavigationDestination(
                  icon: Icon(d.icon, color: AppColors.secondaryText),
                  selectedIcon: Icon(d.selectedIcon, color: AppColors.cyanAccent),
                  label: d.label,
                );
              }).toList(),
            ),
    );
  }
}

class _UserNavDestination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _UserNavDestination(this.label, this.icon, this.selectedIcon);
}
