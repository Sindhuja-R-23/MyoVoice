import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class ArchitectureScreen extends StatelessWidget {
  const ArchitectureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      children: [
        const SectionHeader(
          title: 'System Architecture',
          subtitle: 'End-to-end signal flow from anatomical muscle biopotentials to synthetic vocalization.',
          badge: StatusBadge(
            label: 'FULL SIGNAL PATH',
            color: AppColors.cyanAccent,
          ),
        ),
        const SizedBox(height: 18),

        // Prominent Hardware Safety Notice
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.6)),
          ),
          child: const Row(
            children: [
              Icon(Icons.electrical_services_rounded, color: AppColors.warning, size: 24),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Hardware Validation Precondition: Final microphone impedance buffering and galvanic skin isolation on the MyoWare electrodes must be bench-certified before treating the hardware pipeline as operational.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        // Interactive Architecture Flow Chart Card
        GlowCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'PHYSICAL TO DIGITAL DATAFLOW',
                style: TextStyle(
                  color: AppColors.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 16),

              // Sensor Inputs
              Row(
                children: [
                  Expanded(
                    child: _FlowNode(
                      title: 'MyoWare 2.0 sEMG',
                      subtitle: 'Submental muscle activation',
                      status: 'Hardware Bench Tested',
                      statusColor: AppColors.success,
                      icon: Icons.monitor_heart,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.add, color: AppColors.secondaryText, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _FlowNode(
                      title: 'Throat Microphone',
                      subtitle: 'Thyroid cartilage vibration',
                      status: 'Interface In Validation',
                      statusColor: AppColors.warning,
                      icon: Icons.mic_external_on,
                    ),
                  ),
                ],
              ),

              const _FlowArrowDown(label: 'Analog Biopotential & Piezo Signals'),

              // ESP32 Microcontroller
              _FlowNode(
                title: 'ESP32 DevKit V1 Microcontroller',
                subtitle: 'ADC sampling at 1000 Hz • Nordic BLE UART packet streaming',
                status: 'Firmware Prototype In Development',
                statusColor: AppColors.cyanAccent,
                icon: Icons.memory,
              ),

              const _FlowArrowDown(label: 'BLE 4.2 GATT Telemetry Stream'),

              // Mobile App
              _FlowNode(
                title: 'Mobile Application (Flutter Runtime)',
                subtitle: 'Packet parsing, dynamic buffering, user UI & clinician controls',
                status: 'Implemented (Active Workspace)',
                statusColor: AppColors.success,
                icon: Icons.phone_android,
              ),

              const _FlowArrowDown(label: 'Framed Time-Series Window Buffer'),

              // Preprocessing
              _FlowNode(
                title: 'Signal Preprocessing & Feature Extraction',
                subtitle: '50Hz notch filter, bandpass (20-450Hz), RMS, MAV, STFT Spectrogram',
                status: 'Algorithms Defined',
                statusColor: AppColors.primaryElectricBlue,
                icon: Icons.tune,
              ),

              const _FlowArrowDown(label: 'Extracted Feature Vectors'),

              // Word Recognition
              _FlowNode(
                title: 'Word Recognition AI Model',
                subtitle: 'Deep neural network (CNN-LSTM / Transformer) predicting word label',
                status: 'Pipeline Planned (Simulated Stream)',
                statusColor: AppColors.warning,
                icon: Icons.psychology,
              ),

              const _FlowArrowDown(label: 'Predicted Token + Confidence Metric'),

              // Text Display
              _FlowNode(
                title: 'Recognized Text Verification',
                subtitle: 'High-contrast assistive UI allowing user review or direct confirmation',
                status: 'Implemented in Communication Workspace',
                statusColor: AppColors.success,
                icon: Icons.subtitles,
              ),

              const _FlowArrowDown(label: 'Spoken Speech Generation Trigger'),

              // Text-to-Speech
              _FlowNode(
                title: 'Text-to-Speech (TTS) Engine',
                subtitle: 'Natural voice synthesis audio output generation',
                status: 'UI Prototype Connected',
                statusColor: AppColors.cyanAccent,
                icon: Icons.volume_up,
              ),

              const _FlowArrowDown(label: 'Digital I2S Audio Bus or Phone Speaker'),

              // Speaker
              _FlowNode(
                title: 'MAX98357A Amplifier & Speaker',
                subtitle: 'Acoustic vocalization of recognized intent for surrounding listeners',
                status: 'Audio Prototype Stage',
                statusColor: AppColors.purple,
                icon: Icons.speaker,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Hardware Component State Matrix
        GlowCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'IMPLEMENTATION STATUS MATRIX',
                style: TextStyle(
                  color: AppColors.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),
              _MatrixRow(
                component: 'MyoWare 2.0 sEMG',
                role: 'Analog submental electrode muscle capture',
                readiness: 'Bench Operational',
                color: AppColors.success,
              ),
              _MatrixRow(
                component: 'Throat Microphone',
                role: 'Piezo contact vibration transduction',
                readiness: 'Awaiting Impedance Matching',
                color: AppColors.warning,
              ),
              _MatrixRow(
                component: 'ESP32 DevKit V1',
                role: 'Dual-core MCU sampling & BLE transceiver',
                readiness: 'Firmware Code Ready',
                color: AppColors.cyanAccent,
              ),
              _MatrixRow(
                component: 'Mobile Frontend',
                role: 'Dual-workspace assistive interface',
                readiness: 'Complete Flutter Build',
                color: AppColors.success,
              ),
              _MatrixRow(
                component: 'AI Recognition Core',
                role: 'Temporal classifier & attention model',
                readiness: 'Simulated Dataset Stream',
                color: AppColors.warning,
              ),
              _MatrixRow(
                component: 'MAX98357A + Speaker',
                role: 'I2S digital audio output playback',
                readiness: 'Bench Wiring Pending',
                color: AppColors.muted,
                isLast: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FlowNode extends StatelessWidget {
  final String title;
  final String subtitle;
  final String status;
  final Color statusColor;
  final IconData icon;

  const _FlowNode({
    required this.title,
    required this.subtitle,
    required this.status,
    required this.statusColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.elevatedSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borders),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: statusColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.primaryText,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    StatusBadge(label: status, color: statusColor),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowArrowDown extends StatelessWidget {
  final String label;

  const _FlowArrowDown({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borders),
              ),
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10,
                  fontFamily: 'monospace',
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Icon(Icons.arrow_downward_rounded, size: 16, color: AppColors.cyanAccent),
          ],
        ),
      ),
    );
  }
}

class _MatrixRow extends StatelessWidget {
  final String component;
  final String role;
  final String readiness;
  final Color color;
  final bool isLast;

  const _MatrixRow({
    required this.component,
    required this.role,
    required this.readiness,
    required this.color,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  component,
                  style: const TextStyle(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(role, style: const TextStyle(color: AppColors.secondaryText, fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: StatusBadge(label: readiness, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
