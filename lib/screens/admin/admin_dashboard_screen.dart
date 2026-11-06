import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/backend_dashboard_summary.dart';
import '../../widgets/raw_emg_live_panel.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final totalParticipants = state.participants.length;
        final totalRecordings = state.recordings.length;
        final totalDatasets = state.datasets.length;
        final isConnected = state.connectionStatus == DeviceConnectionStatus.connected;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            const SectionHeader(
              title: 'Overview Dashboard',
              subtitle: 'System development metrics and pipeline integration status.',
              badge: StatusBadge(
                label: 'DEVELOPER ADMIN',
                color: AppColors.primaryElectricBlue,
              ),
            ),
            const SizedBox(height: 22),

            // Actual data retrieved from Python FastAPI
            const BackendDashboardSummary(),
            const SizedBox(height: 16),

            const RawEmgLivePanel(),

            const SizedBox(height: 22),

            // 6 Summary Metrics Cards
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 650;
                final crossAxisCount = isWide ? 3 : 2;

                return GridView.count(
                  crossAxisCount: crossAxisCount,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: isWide ? 1.6 : 1.35,
                  children: [
                    _MetricCard(
                      title: 'Total Participants',
                      value: '$totalParticipants',
                      subtitle: 'De-identified records',
                      icon: Icons.people_alt_outlined,
                      color: AppColors.primaryElectricBlue,
                    ),
                    _MetricCard(
                      title: 'Total Recordings',
                      value: '$totalRecordings',
                      subtitle: 'Simulated bench trials',
                      icon: Icons.graphic_eq_rounded,
                      color: AppColors.cyanAccent,
                    ),
                    _MetricCard(
                      title: 'Dataset Status',
                      value: '$totalDatasets Active',
                      subtitle: 'CSV 1000 Hz target format',
                      icon: Icons.folder_copy_outlined,
                      color: AppColors.purple,
                    ),
                    _MetricCard(
                      title: 'AI Model Status',
                      value: 'Uncalibrated',
                      subtitle: 'Awaiting clean sEMG data',
                      icon: Icons.psychology_outlined,
                      color: AppColors.warning,
                    ),
                    _MetricCard(
                      title: 'Registered Devices',
                      value: '5 Hardware',
                      subtitle: 'ESP32, MyoWare, Mic, Amp',
                      icon: Icons.devices_other_rounded,
                      color: AppColors.cyanAccent,
                    ),
                    _MetricCard(
                      title: 'ESP32 BLE Link',
                      value: isConnected ? 'Connected' : 'Disconnected',
                      subtitle: isConnected ? '88% Battery • -68dBm' : 'Prototype BLE mode',
                      icon: isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                      color: isConnected ? AppColors.success : AppColors.muted,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 24),

            // Development-status panel (8 items)
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primaryElectricBlue.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.tune_rounded,
                            color: AppColors.primaryElectricBlue, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Development Pipeline Status',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryText,
                          ),
                        ),
                      ),
                      const StatusBadge(
                        label: 'HONEST AUDIT',
                        color: AppColors.cyanAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Clear technical audit distinguishing functional software from planned or bench hardware.',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: AppColors.borders, height: 1),
                  const SizedBox(height: 10),
                  _DevStatusRow(
                    title: '1. Flutter Mobile Interface',
                    description: 'Dual-workspace UI, design system, theme, responsive screens',
                    status: 'COMPLETED (PROTOTYPE)',
                    color: AppColors.success,
                  ),
                  _DevStatusRow(
                    title: '2. ESP32 BLE Telemetry Connection',
                    description: 'Nordic UART / BLE GATT packet streaming service',
                    status: 'MODULAR SIMULATED',
                    color: AppColors.warning,
                  ),
                  _DevStatusRow(
                    title: '3. sEMG Signal Acquisition',
                    description: 'MyoWare 2.0 analog biopotential envelope and raw ADC',
                    status: 'HARDWARE BENCH TESTED',
                    color: AppColors.cyanAccent,
                  ),
                  _DevStatusRow(
                    title: '4. Throat Microphone Acquisition',
                    description: 'Piezo contact microphone buffer circuit & wiring',
                    status: 'INTERFACE PENDING',
                    color: AppColors.muted,
                  ),
                  _DevStatusRow(
                    title: '5. Dataset Preparation Pipeline',
                    description: 'De-identified vocabulary labeling and metadata registry',
                    status: 'FUNCTIONAL IN-MEMORY',
                    color: AppColors.success,
                  ),
                  _DevStatusRow(
                    title: '6. AI Model Training Pipeline',
                    description: 'Feature extraction (RMS, MAV, FFT) & classifier training',
                    status: 'PIPELINE PLANNED',
                    color: AppColors.muted,
                  ),
                  _DevStatusRow(
                    title: '7. Real-Time Word Recognition',
                    description: 'On-device TFLite inference from streaming windows',
                    status: 'SIMULATED STREAM',
                    color: AppColors.warning,
                  ),
                  _DevStatusRow(
                    title: '8. Text-to-Speech Output',
                    description: 'Speech synthesis trigger with audio output destination',
                    status: 'UI CONNECTED',
                    color: AppColors.success,
                    isLast: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // System architecture card (5 stages)
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.cyanAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.account_tree_outlined,
                            color: AppColors.cyanAccent, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'System Architecture (5 Stages)',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _ArchitectureStageItem(
                    step: '01',
                    title: 'Sensor Acquisition',
                    description:
                        'MyoWare 2.0 sEMG on neck/submental muscles + Throat contact microphone transucing vocal vibrations.',
                    stageStatus: 'Hardware Prototype Ready',
                    color: AppColors.primaryElectricBlue,
                  ),
                  _ArchitectureStageItem(
                    step: '02',
                    title: 'Signal Preprocessing',
                    description:
                        'Analog bandpass filtering (20–450 Hz for EMG), ADC digitization on ESP32, 50Hz notch filtering, and sliding window framing.',
                    stageStatus: 'Algorithms Defined',
                    color: AppColors.cyanAccent,
                  ),
                  _ArchitectureStageItem(
                    step: '03',
                    title: 'Word Recognition (AI Engine)',
                    description:
                        'Deep learning classifier (CNN-LSTM / Transformer) predicting intended vocabulary words with confidence scoring.',
                    stageStatus: 'Awaiting Labeled Dataset',
                    color: AppColors.warning,
                  ),
                  _ArchitectureStageItem(
                    step: '04',
                    title: 'Text Display & Verification',
                    description:
                        'Mobile application displays recognized text with confidence indicator, allowing user review or instant approval.',
                    stageStatus: 'Active in App UI',
                    color: AppColors.success,
                  ),
                  _ArchitectureStageItem(
                    step: '05',
                    title: 'Speech Generation',
                    description:
                        'Mobile TTS or ESP32 MAX98357A I2S amplifier drives neckband speaker to vocalize the approved words out loud.',
                    stageStatus: 'Audio Route Configured',
                    color: AppColors.purple,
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

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(icon, color: color, size: 18),
            ],
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _DevStatusRow extends StatelessWidget {
  final String title;
  final String description;
  final String status;
  final Color color;
  final bool isLast;

  const _DevStatusRow({
    required this.title,
    required this.description,
    required this.status,
    required this.color,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusBadge(label: status, color: color),
        ],
      ),
    );
  }
}

class _ArchitectureStageItem extends StatelessWidget {
  final String step;
  final String title;
  final String description;
  final String stageStatus;
  final Color color;
  final bool isLast;

  const _ArchitectureStageItem({
    required this.step,
    required this.title,
    required this.description,
    required this.stageStatus,
    required this.color,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.4)),
            ),
            child: Text(
              step,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primaryText,
                      ),
                    ),
                    Text(
                      stageStatus,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
