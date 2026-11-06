import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class DatasetScreen extends StatefulWidget {
  const DatasetScreen({super.key});

  @override
  State<DatasetScreen> createState() => _DatasetScreenState();
}

class _DatasetScreenState extends State<DatasetScreen> {
  final TextEditingController _newLabelController = TextEditingController();
  String? _selectedDatasetId;

  @override
  void dispose() {
    _newLabelController.dispose();
    super.dispose();
  }

  void _showCreateDatasetDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final wordsCtrl = TextEditingController(text: 'YES, NO, HELLO, HELP');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: const Text('Create New Dataset Corpus'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  style: const TextStyle(color: AppColors.primaryText),
                  decoration: const InputDecoration(
                    labelText: 'Dataset Name',
                    hintText: 'e.g. Clinical Assist Corpus v2',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: descCtrl,
                  style: const TextStyle(color: AppColors.primaryText),
                  decoration: const InputDecoration(
                    labelText: 'Description & Target Context',
                    hintText: 'e.g. Daily patient comfort expressions',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: wordsCtrl,
                  style: const TextStyle(color: AppColors.primaryText),
                  decoration: const InputDecoration(
                    labelText: 'Comma-Separated Word Labels',
                    hintText: 'HELLO, WATER, PAIN, YES, NO',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          FilledButton(
            onPressed: () {
              final name = titleCtrl.text.trim();
              if (name.isNotEmpty) {
                final words = wordsCtrl.text
                    .split(',')
                    .map((w) => w.trim().toUpperCase())
                    .where((w) => w.isNotEmpty)
                    .toList();
                AppState.instance.addDataset(
                  name,
                  descCtrl.text.trim().isEmpty ? 'General speech dataset' : descCtrl.text.trim(),
                  words,
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Create Dataset'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog() {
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
            Icon(Icons.file_upload_outlined, color: AppColors.cyanAccent),
            SizedBox(width: 10),
            Text('Import Sensor Time-Series Data'),
          ],
        ),
        content: SizedBox(
          width: 450,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Supported Input Formats:',
                style: TextStyle(
                  color: AppColors.primaryText,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                '• CSV with columns: [timestamp_ms, semg_envelope_mv, semg_raw_mv, throat_mic_adc, word_label]\n'
                '• NumPy .npy time-series matrix (channels=2, Fs=1000Hz)\n'
                '• Audio WAV (16-bit PCM for throat microphone validation)',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 12, height: 1.5),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.elevatedSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borders),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 24),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Validation Check: Sensor sampling rates must be locked to 1,000 Hz ±2% to prevent phase distortion during AI inference.',
                        style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondaryText)),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.check, size: 16),
            label: const Text('Simulate Import Test'),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Simulated sample batch imported successfully into local corpus.'),
                ),
              );
            },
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
        final datasets = AppState.instance.datasets;
        final selected = datasets.firstWhere(
          (d) => d.id == _selectedDatasetId,
          orElse: () => datasets.first,
        );

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            SectionHeader(
              title: 'Dataset Management',
              subtitle: 'Curate, annotate, and validate speech-related sEMG & throat vibration datasets.',
              trailing: Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _showImportDialog,
                    icon: const Icon(Icons.upload_file, size: 16),
                    label: const Text('Import CSV'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.cyanAccent,
                      side: const BorderSide(color: AppColors.cyanAccent),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: _showCreateDatasetDialog,
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('New Dataset'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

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
                  Icon(Icons.info_outline, color: AppColors.warning, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Research Disclaimer: Word labels defined here structure future recording sessions. They are not fabricated sensor recordings and have not been falsely claimed as pre-recorded patient data.',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Dataset Selector Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: datasets.map((d) {
                  final isSelected = d.id == selected.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: isSelected,
                      label: Text(d.name),
                      selectedColor: AppColors.primaryElectricBlue.withValues(alpha: 0.25),
                      backgroundColor: AppColors.cardBackground,
                      side: BorderSide(
                        color: isSelected ? AppColors.cyanAccent : AppColors.borders,
                      ),
                      labelStyle: TextStyle(
                        color: isSelected ? AppColors.cyanAccent : AppColors.secondaryText,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (_) => setState(() => _selectedDatasetId = d.id),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // Selected Dataset Detail Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selected.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              selected.description,
                              style: const TextStyle(
                                color: AppColors.secondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge(label: selected.status, color: AppColors.cyanAccent),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.borders, height: 1),
                  const SizedBox(height: 16),

                  // Metrics summary
                  Row(
                    children: [
                      _DatasetStat(
                        label: 'Total Samples',
                        value: '${selected.sampleCount}',
                        color: AppColors.primaryElectricBlue,
                      ),
                      _DatasetStat(
                        label: 'Vocabulary Size',
                        value: '${selected.wordLabels.length} words',
                        color: AppColors.cyanAccent,
                      ),
                      _DatasetStat(
                        label: 'Signal Quality',
                        value: '${selected.qualityScore}% SNR',
                        color: AppColors.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Format Specification
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borders),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DATASET SPECIFICATIONS',
                          style: TextStyle(
                            color: AppColors.cyanAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          selected.formatInfo,
                          style: const TextStyle(color: AppColors.primaryText, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                  const Text(
                    'VOCABULARY WORD LABELS',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Word label chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selected.wordLabels.map((label) {
                      return Chip(
                        label: Text(label),
                        deleteIcon: const Icon(Icons.close, size: 14),
                        onDeleted: () {
                          AppState.instance.removeWordLabelFromDataset(selected.id, label);
                        },
                        backgroundColor: AppColors.elevatedSurface,
                        side: const BorderSide(color: AppColors.borders),
                        labelStyle: const TextStyle(
                          color: AppColors.primaryText,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),
                  // Add word label field
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newLabelController,
                          style: const TextStyle(color: AppColors.primaryText),
                          decoration: InputDecoration(
                            hintText: 'Add new target word (e.g. ASSISTANCE)',
                            prefixIcon: const Icon(Icons.label_outline,
                                color: AppColors.secondaryText, size: 18),
                            fillColor: AppColors.elevatedSurface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onSubmitted: (val) {
                            if (val.trim().isNotEmpty) {
                              AppState.instance.addWordLabelToDataset(selected.id, val);
                              _newLabelController.clear();
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.icon(
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add Word'),
                        onPressed: () {
                          final text = _newLabelController.text.trim();
                          if (text.isNotEmpty) {
                            AppState.instance.addWordLabelToDataset(selected.id, text);
                            _newLabelController.clear();
                          }
                        },
                      ),
                    ],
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

class _DatasetStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DatasetStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
