import 'package:flutter/material.dart';
import '../../theme/accessibility_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';
import '../welcome_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  bool _autoReconnect = true;
  bool _hardwareLogging = true;
  String _selectedBaud = '115200';
  final int _bufferWindow = 1024;

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: const Text('Sign Out from Admin?'),
        content: const Text(
          'You will return to the Welcome screen. Any un-saved memory records from this session will be reset.',
          style: TextStyle(color: AppColors.secondaryText, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (_) => false,
              );
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AccessibilityController.instance,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            const SectionHeader(
              title: 'Admin Settings',
              subtitle: 'System environment configuration, storage quotas, and security controls.',
              badge: StatusBadge(
                label: 'RESEARCH CONSOLE',
                color: AppColors.primaryElectricBlue,
              ),
            ),
            const SizedBox(height: 20),

            // Hardware & BLE Communication Parameters
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'HARDWARE & SERIAL PARAMETERS',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('BLE Auto-Reconnect', style: TextStyle(color: AppColors.primaryText, fontSize: 14)),
                    subtitle: const Text('Automatically attempt pairing when ESP32 advertisement is detected', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    value: _autoReconnect,
                    activeThumbColor: AppColors.cyanAccent,
                    onChanged: (val) => setState(() => _autoReconnect = val),
                  ),
                  const Divider(color: AppColors.borders, height: 1),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Raw ADC Logging', style: TextStyle(color: AppColors.primaryText, fontSize: 14)),
                    subtitle: const Text('Dump streaming sEMG telemetry to local RAM buffer for offline FFT', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    value: _hardwareLogging,
                    activeThumbColor: AppColors.cyanAccent,
                    onChanged: (val) => setState(() => _hardwareLogging = val),
                  ),
                  const Divider(color: AppColors.borders, height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Serial Baud Rate', style: TextStyle(color: AppColors.primaryText, fontSize: 14)),
                            Text('UART communication speed for bench debug', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                          ],
                        ),
                        DropdownButton<String>(
                          value: _selectedBaud,
                          dropdownColor: AppColors.cardBackground,
                          items: ['9600', '115200', '921600'].map((b) {
                            return DropdownMenuItem(value: b, child: Text('$b baud', style: const TextStyle(color: AppColors.cyanAccent)));
                          }).toList(),
                          onChanged: (v) => setState(() => _selectedBaud = v!),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: AppColors.borders, height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Sliding Window Size', style: TextStyle(color: AppColors.primaryText, fontSize: 14)),
                            Text('Time-series samples per inference window', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                          ],
                        ),
                        Text('$_bufferWindow samples (~1.02s)', style: const TextStyle(color: AppColors.cyanAccent, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Dataset Storage & Cache Information
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'DATASET STORAGE & PRIVACY',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _InfoItem(label: 'Storage Location', value: 'App Sandbox Cache / Sandboxed Local Storage'),
                  _InfoItem(label: 'Total Cached Trials', value: '14 Recordings (~480 KB in RAM)'),
                  _InfoItem(label: 'Data Retention Standard', value: 'Local Ephemeral (Cleared on App Restart)'),
                  _InfoItem(label: 'Compliance Protocol', value: 'HIPAA & GDPR de-identification principle adhered to'),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Simulated dataset export: Downloaded JSON bundle.')),
                      );
                    },
                    icon: const Icon(Icons.download, size: 16),
                    label: const Text('Export Labeled Corpus (.zip)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Application & Build Information
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'APPLICATION BUILD INFO',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _InfoItem(label: 'App Name', value: 'MyoVoice Mobile Assistive Interface'),
                  _InfoItem(label: 'Release Tagline', value: 'Your Voice, Your Words'),
                  _InfoItem(label: 'Software Version', value: '1.0.0-dev (Build #42)'),
                  _InfoItem(label: 'Framework', value: 'Flutter 3.47.7 • Dart 3.13.5 (Null-Safe)'),
                  _InfoItem(label: 'Target Platforms', value: 'Android 14+, Windows Desktop, Web'),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Logout Action
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _handleLogout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Exit Admin Workspace'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;

  const _InfoItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(label, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.primaryText, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
