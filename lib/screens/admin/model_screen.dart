import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class ModelScreen extends StatelessWidget {
  const ModelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      children: [
        const SectionHeader(
          title: 'AI Model Management',
          subtitle: 'Deep learning classification pipeline for sEMG & throat vibration silent speech recognition.',
          badge: StatusBadge(
            label: 'EDGE AI ENGINE',
            color: AppColors.purple,
          ),
        ),
        const SizedBox(height: 20),

        // Honest Model Status Warning
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borders),
          ),
          child: const Row(
            children: [
              Icon(Icons.psychology_alt_outlined, color: AppColors.warning, size: 24),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Integrity Notice: No fabricated accuracy metrics (such as fake 99.4% benchmarks) are displayed. The model architecture is structured in code, and true weights await training on an empirical multi-subject sensor corpus.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Primary Model Overview Card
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
                          color: AppColors.purple.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.psychology, color: AppColors.purple, size: 28),
                      ),
                      const SizedBox(width: 14),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MyoVoice-Transformer-Mini',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryText,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Temporal Convolutional + Attention Network',
                            style: TextStyle(color: AppColors.cyanAccent, fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const StatusBadge(label: 'v0.1.0-alpha', color: AppColors.cyanAccent),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(color: AppColors.borders, height: 1),
              const SizedBox(height: 16),

              _ModelDetailRow(label: 'Model Architecture', value: '1D-CNN + BiLSTM + Scaled Dot-Product Attention'),
              _ModelDetailRow(label: 'Target Vocabulary', value: '12 Essential Commands & Daily Assist Words'),
              _ModelDetailRow(label: 'Training Status', value: 'Pipeline Configured (Pending empirical sensor dataset)'),
              _ModelDetailRow(label: 'Training Dataset', value: 'Core Vocabulary v1 (DS-001)'),
              _ModelDetailRow(label: 'Validation Metrics', value: 'Target Accuracy: >85% Top-1, <45ms Latency'),
              _ModelDetailRow(label: 'Model Export Status', value: 'TFLite FlatBuffer quantization pipeline planned'),
              _ModelDetailRow(label: 'Mobile Inference Mode', value: 'Simulated preview stream with confidence scoring'),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 6 Lifecycle Stages of the AI Pipeline
        const Text(
          'AI LIFECYCLE STAGES (6 STAGES)',
          style: TextStyle(
            color: AppColors.cyanAccent,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 14),

        _LifecycleStageCard(
          stageNumber: '01',
          title: 'Dataset Preparation',
          description:
              'Collecting paired sEMG and throat contact microphone trials across multiple subjects with standardized electrode placements.',
          status: 'IN PROGRESS (VOCABULARY DEFINED)',
          statusColor: AppColors.cyanAccent,
          icon: Icons.dataset_outlined,
        ),
        _LifecycleStageCard(
          stageNumber: '02',
          title: 'Signal Preprocessing & Feature Extraction',
          description:
              'Computing Root Mean Square (RMS), Mean Absolute Value (MAV), Waveform Length (WL), and Short-Time Fourier Transform spectrograms.',
          status: 'ALGORITHMS DESIGNED',
          statusColor: AppColors.primaryElectricBlue,
          icon: Icons.tune,
        ),
        _LifecycleStageCard(
          stageNumber: '03',
          title: 'Model Training',
          description:
              'Cross-entropy loss optimization on training splits with cross-validation across subjects to ensure speaker independence.',
          status: 'PIPELINE PREPARED',
          statusColor: AppColors.warning,
          icon: Icons.model_training,
        ),
        _LifecycleStageCard(
          stageNumber: '04',
          title: 'Validation & Evaluation',
          description:
              'Benchmarking confusion matrices, per-word precision/recall, and noise robustness against swallowing or head turning artifacts.',
          status: 'PENDING MODEL WEIGHTS',
          statusColor: AppColors.muted,
          icon: Icons.rule_folder_outlined,
        ),
        _LifecycleStageCard(
          stageNumber: '05',
          title: 'Model Export & Quantization',
          description:
              'Conversion from PyTorch/TensorFlow to TensorFlow Lite (TFLite) 8-bit integer quantization for efficient mobile execution.',
          status: 'TOOLCHAIN TARGETED',
          statusColor: AppColors.muted,
          icon: Icons.save_alt_rounded,
        ),
        _LifecycleStageCard(
          stageNumber: '06',
          title: 'Mobile On-Device Deployment',
          description:
              'Edge inference executing directly inside the Flutter app runtime with zero network latency and complete privacy.',
          status: 'RUNTIME WRAPPER PREPARED',
          statusColor: AppColors.success,
          icon: Icons.phone_android_rounded,
          isLast: true,
        ),
      ],
    );
  }
}

class _ModelDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _ModelDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 155,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontWeight: FontWeight.w600,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LifecycleStageCard extends StatelessWidget {
  final String stageNumber;
  final String title;
  final String description;
  final String status;
  final Color statusColor;
  final IconData icon;
  final bool isLast;

  const _LifecycleStageCard({
    required this.stageNumber,
    required this.title,
    required this.description,
    required this.status,
    required this.statusColor,
    required this.icon,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: statusColor.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, color: statusColor, size: 22),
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
                      '$stageNumber. $title',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primaryText,
                      ),
                    ),
                    StatusBadge(label: status, color: statusColor),
                  ],
                ),
                const SizedBox(height: 6),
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
