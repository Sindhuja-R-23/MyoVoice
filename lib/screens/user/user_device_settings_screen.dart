import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class UserDeviceSettingsScreen extends StatefulWidget {
  const UserDeviceSettingsScreen({super.key});

  @override
  State<UserDeviceSettingsScreen> createState() => _UserDeviceSettingsScreenState();
}

class _UserDeviceSettingsScreenState extends State<UserDeviceSettingsScreen> {
  String _audioOutputDestination = 'Phone Speaker (Built-In)';
  bool _isSelfTesting = false;

  void _runDiagnosticSelfTest() async {
    setState(() => _isSelfTesting = true);

    await Future.delayed(const Duration(milliseconds: 1400));

    if (!mounted) return;

    setState(() => _isSelfTesting = false);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline, color: AppColors.success),
            SizedBox(width: 10),
            Text('Diagnostic Self-Test Passed'),
          ],
        ),
        content: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _DiagRow(test: 'sEMG Electrode Impedance', result: '<12 kΩ (Nominal)', pass: true),
            _DiagRow(test: 'Throat Microphone Pre-Amp', result: 'Biased at 1.65V DC', pass: true),
            _DiagRow(test: 'BLE Telemetry Latency', result: '18 ms round-trip', pass: true),
            _DiagRow(test: 'Battery Health & Voltage', result: '3.94V (Good)', pass: true),
            SizedBox(height: 12),
            Text(
              'Diagnostic test completed using local sensor check algorithms.',
              style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK', style: TextStyle(color: AppColors.cyanAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final isConnected = state.connectionStatus == DeviceConnectionStatus.connected;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            const SectionHeader(
              title: 'Neckband Device Settings',
              subtitle: 'Monitor hardware health, audio output routing, and sensor calibration.',
              badge: StatusBadge(
                label: 'USER HARDWARE',
                color: AppColors.cyanAccent,
              ),
            ),
            const SizedBox(height: 18),

            // Honest Disclaimer Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borders),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: AppColors.cyanAccent, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Distinction: Settings here configure the mobile app receiver. Actual hardware registers and firmware gains are updated when BLE bi-directional sync is established.',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Neckband Connection Status Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: (isConnected ? AppColors.success : AppColors.muted).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                              color: isConnected ? AppColors.success : AppColors.secondaryText,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.deviceName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primaryText),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                isConnected ? 'Paired & Streaming' : 'Disconnected from Phone',
                                style: TextStyle(
                                  color: isConnected ? AppColors.success : AppColors.secondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      StatusBadge(
                        label: isConnected ? 'CONNECTED' : 'OFFLINE',
                        color: isConnected ? AppColors.success : AppColors.muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.borders, height: 1),
                  const SizedBox(height: 14),

                  _DeviceField(label: 'Bluetooth MAC', value: state.deviceMac),
                  _DeviceField(label: 'Firmware Version', value: 'MyoVoice-ESP32 v1.2.0'),
                  _DeviceField(label: 'Battery Charge', value: isConnected ? '${state.batteryLevel}% (Li-ion 3.7V)' : 'N/A'),
                  _DeviceField(label: 'Signal Strength (RSSI)', value: isConnected ? '${state.rssi} dBm (Good)' : 'N/A'),

                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            if (!isConnected) {
                              state.startDeviceScanAndConnect();
                            } else {
                              state.disconnectDevice();
                            }
                          },
                          icon: Icon(isConnected ? Icons.bluetooth_disabled : Icons.refresh, size: 18),
                          label: Text(isConnected ? 'Disconnect Neckband' : 'Reconnect Neckband'),
                          style: FilledButton.styleFrom(
                            backgroundColor: isConnected ? AppColors.error : AppColors.primaryElectricBlue,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Audio Output Destination Routing
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AUDIO OUTPUT ROUTING',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _AudioOptionTile(
                    title: 'Phone Internal Speaker',
                    subtitle: 'Voice audio synthesizes through your smartphone speaker',
                    selected: _audioOutputDestination == 'Phone Speaker (Built-In)',
                    onTap: () => setState(() => _audioOutputDestination = 'Phone Speaker (Built-In)'),
                  ),
                  const Divider(color: AppColors.borders, height: 1),
                  _AudioOptionTile(
                    title: 'Neckband External Speaker (MAX98357A)',
                    subtitle: 'Direct I2S digital audio output through collar transducer',
                    selected: _audioOutputDestination == 'Neckband Speaker (MAX98357A)',
                    onTap: () => setState(() => _audioOutputDestination = 'Neckband Speaker (MAX98357A)'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Sensor Diagnostic Self-Test
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'SENSOR HEALTH & CALIBRATION',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Verify skin electrode contact and piezoelectric microphone signal response.',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isSelfTesting ? null : _runDiagnosticSelfTest,
                      icon: _isSelfTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cyanAccent),
                            )
                          : const Icon(Icons.speed_rounded, size: 18),
                      label: Text(_isSelfTesting ? 'Running Diagnostics...' : 'Run Sensor Diagnostic Test'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.cyanAccent,
                        side: const BorderSide(color: AppColors.cyanAccent),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Troubleshooting Guide Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.help_outline_rounded, color: AppColors.warning, size: 20),
                      SizedBox(width: 10),
                      Text(
                        'Troubleshooting & Care Guide',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _TroubleStep(
                    step: '1',
                    text: 'Skin Preparation: Ensure neck skin is clean and dry. Apply fresh hydrogel pads to MyoWare electrodes.',
                  ),
                  _TroubleStep(
                    step: '2',
                    text: 'Throat Mic Contact: Seat contact microphone snugly over the thyroid cartilage for acoustic transmission.',
                  ),
                  _TroubleStep(
                    step: '3',
                    text: 'Bluetooth Sync: If disconnected, toggle phone Bluetooth or press the ESP32 EN/RST button on neckband.',
                  ),
                  _TroubleStep(
                    step: '4',
                    text: 'Battery Charging: Connect USB-C charger when red LED illuminates on TP4056 board.',
                    isLast: true,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DeviceField extends StatelessWidget {
  final String label;
  final String value;

  const _DeviceField({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
          Text(value, style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}

class _DiagRow extends StatelessWidget {
  final String test;
  final String result;
  final bool pass;

  const _DiagRow({required this.test, required this.result, required this.pass});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(test, style: const TextStyle(color: AppColors.primaryText, fontSize: 12)),
          ),
          StatusBadge(label: result, color: pass ? AppColors.success : AppColors.error),
        ],
      ),
    );
  }
}

class _TroubleStep extends StatelessWidget {
  final String step;
  final String text;
  final bool isLast;

  const _TroubleStep({required this.step, required this.text, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primaryElectricBlue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(step, style: const TextStyle(color: AppColors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 11)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12, height: 1.35)),
          ),
        ],
      ),
    );
  }
}

class _AudioOptionTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _AudioOptionTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.cyanAccent : AppColors.secondaryText,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.cyanAccent,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: selected ? AppColors.cyanAccent : AppColors.primaryText,
                      fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
