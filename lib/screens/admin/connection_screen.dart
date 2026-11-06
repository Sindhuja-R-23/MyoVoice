import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final status = state.connectionStatus;
        final isConnected = status == DeviceConnectionStatus.connected;
        final isConnecting = status == DeviceConnectionStatus.connecting;
        final isScanning = status == DeviceConnectionStatus.scanning;
        final isError = status == DeviceConnectionStatus.error;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            SectionHeader(
              title: 'ESP32 Device Connection',
              subtitle: 'Manage Bluetooth Low Energy (BLE) telemetry link with the MyoVoice neckband controller.',
              badge: StatusBadge(
                label: isConnected ? 'BLE CONNECTED' : 'BLE OFFLINE',
                color: isConnected ? AppColors.success : AppColors.muted,
              ),
            ),
            const SizedBox(height: 18),

            // Honest Prototype Disclaimer
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borders),
              ),
              child: const Row(
                children: [
                  Icon(Icons.bluetooth_searching_rounded, color: AppColors.cyanAccent, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Modular BLE Service: This screen exercises the Bluetooth state machine and GATT telemetry parsing. True ESP32 firmware RF broadcasting requires calibrated physical pairing.',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Connection Controller Card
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
                              color: (isConnected ? AppColors.success : AppColors.primaryElectricBlue)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              isConnected ? Icons.bluetooth_connected : Icons.bluetooth,
                              color: isConnected ? AppColors.success : AppColors.cyanAccent,
                              size: 26,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.deviceName,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'MAC: ${state.deviceMac} • Nordic UART Service',
                                style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                      _buildStatusIndicator(status),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: AppColors.borders, height: 1),
                  const SizedBox(height: 18),

                  if (isScanning) ...[
                    _buildScanningState(),
                  ] else if (isConnecting) ...[
                    _buildConnectingState(),
                  ] else if (isError) ...[
                    _buildErrorState(context, state),
                  ] else if (isConnected) ...[
                    _buildConnectedInfo(state),
                  ] else ...[
                    _buildDisconnectedState(state),
                  ],

                  const SizedBox(height: 20),

                  // Connect / Disconnect Buttons
                  Row(
                    children: [
                      if (!isConnected && !isScanning && !isConnecting)
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: () => state.startDeviceScanAndConnect(),
                            icon: const Icon(Icons.bluetooth_searching, size: 18),
                            label: const Text('Scan & Connect to ESP32'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primaryElectricBlue,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      if (isConnected) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => state.disconnectDevice(),
                            icon: const Icon(Icons.bluetooth_disabled, size: 18),
                            label: const Text('Disconnect Device'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                              side: const BorderSide(color: AppColors.error),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      ],
                      if (isScanning || isConnecting)
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => state.disconnectDevice(),
                            icon: const Icon(Icons.cancel_outlined, size: 18),
                            label: const Text('Cancel Search'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.secondaryText,
                              side: const BorderSide(color: AppColors.borders),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                      const SizedBox(width: 10),
                      IconButton(
                        tooltip: 'Simulate Connection Error',
                        icon: const Icon(Icons.bug_report_outlined, color: AppColors.secondaryText),
                        onPressed: () => state.simulateConnectionError(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Telemetry & Packet Buffer Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TELEMETRY DATA STREAM SPECIFICATION',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _TelemetryRow(
                    label: 'GATT Service UUID',
                    value: '6E400001-B5A3-F393-E0A9-E50E24DCCA9E (NUS)',
                  ),
                  _TelemetryRow(
                    label: 'TX Characteristic (Notify)',
                    value: '6E400003-B5A3-F393-E0A9-E50E24DCCA9E',
                  ),
                  _TelemetryRow(
                    label: 'RX Characteristic (Write)',
                    value: '6E400002-B5A3-F393-E0A9-E50E24DCCA9E',
                  ),
                  _TelemetryRow(
                    label: 'Packet Structure',
                    value: 'Header (2B) + EMG (2B) + Mic (2B) + Batt (1B) + CRC (1B)',
                  ),
                  _TelemetryRow(
                    label: 'Sampling Transmission Rate',
                    value: isConnected ? '${state.packetsPerSecond} packets/sec (~12.8 KB/s)' : '0 packets/sec',
                  ),
                  _TelemetryRow(
                    label: 'Estimated Latency',
                    value: isConnected ? '24 ms (BLE Connection Interval: 7.5ms)' : 'N/A',
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatusIndicator(DeviceConnectionStatus status) {
    switch (status) {
      case DeviceConnectionStatus.connected:
        return const StatusBadge(label: 'CONNECTED', color: AppColors.success);
      case DeviceConnectionStatus.connecting:
        return const StatusBadge(label: 'CONNECTING...', color: AppColors.warning);
      case DeviceConnectionStatus.scanning:
        return const StatusBadge(label: 'SCANNING BLE...', color: AppColors.cyanAccent);
      case DeviceConnectionStatus.error:
        return const StatusBadge(label: 'ERROR', color: AppColors.error);
      case DeviceConnectionStatus.disconnected:
        return const StatusBadge(label: 'DISCONNECTED', color: AppColors.muted);
    }
  }

  Widget _buildScanningState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.cyanAccent),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Scanning 2.4 GHz advertising channels for "MyoVoice-ESP32-BLE"...',
              style: TextStyle(color: AppColors.primaryText, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectingState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryElectricBlue),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'Device found! Negotiating MTU (247 bytes) and establishing GATT session...',
              style: TextStyle(color: AppColors.primaryText, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, AppState state) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Connection Error Encountered',
                style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            state.connectionError ?? 'BLE pairing timed out.',
            style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildConnectedInfo(AppState state) {
    return Row(
      children: [
        _DetailStat(label: 'Battery Level', value: '${state.batteryLevel}%', icon: Icons.battery_full, color: AppColors.success),
        _DetailStat(label: 'Signal Strength', value: '${state.rssi} dBm', icon: Icons.network_cell, color: AppColors.cyanAccent),
        _DetailStat(label: 'Packet Rate', value: '${state.packetsPerSecond}/s', icon: Icons.sync, color: AppColors.primaryElectricBlue),
      ],
    );
  }

  Widget _buildDisconnectedState(AppState state) {
    return const Text(
      'Neckband controller is currently offline. Press "Scan & Connect to ESP32" to initiate BLE discovery.',
      style: TextStyle(color: AppColors.secondaryText, fontSize: 13, height: 1.4),
    );
  }
}

class _DetailStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _DetailStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.elevatedSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borders),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _TelemetryRow extends StatelessWidget {
  final String label;
  final String value;

  const _TelemetryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontFamily: 'monospace',
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
