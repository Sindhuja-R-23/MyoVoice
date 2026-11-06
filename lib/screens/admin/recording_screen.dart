import 'dart:async';
import 'package:flutter/material.dart';
import '../../models/recording.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/waveform_painter.dart';

class RecordingScreen extends StatefulWidget {
  const RecordingScreen({super.key});

  @override
  State<RecordingScreen> createState() => _RecordingScreenState();
}

class _RecordingScreenState extends State<RecordingScreen> {
  String? _selectedParticipantId;
  String? _selectedTargetWord;
  bool _isRecording = false;
  double _elapsedSeconds = 0.0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    final state = AppState.instance;
    if (state.participants.isNotEmpty) {
      _selectedParticipantId = state.participants.first.id;
    }
    if (state.datasets.isNotEmpty && state.datasets.first.wordLabels.isNotEmpty) {
      _selectedTargetWord = state.datasets.first.wordLabels.first;
    }
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    super.dispose();
  }

  void _startRecording() {
    setState(() {
      _isRecording = true;
      _elapsedSeconds = 0.0;
    });

    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      setState(() {
        _elapsedSeconds += 0.1;
      });
    });
  }

  void _stopRecording() {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
    });
  }

  void _saveRecording() {
    if (_elapsedSeconds < 0.5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Recording too short (minimum 0.5s required).')),
      );
      return;
    }

    final state = AppState.instance;
    final participant = state.participants.firstWhere(
      (p) => p.id == _selectedParticipantId,
      orElse: () => state.participants.first,
    );

    final item = RecordingItem(
      id: 'REC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      participantId: participant.id,
      participantName: participant.name,
      wordLabel: _selectedTargetWord ?? 'HELLO',
      durationSeconds: double.parse(_elapsedSeconds.toStringAsFixed(1)),
      timestamp: DateTime.now(),
      isSimulated: true,
      channels: const ['sEMG (Ch1 ADC)', 'Throat Mic (Ch2 ADC)'],
      sampleRate: 1000,
    );

    state.addRecording(item);

    setState(() {
      _elapsedSeconds = 0.0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved recording sample for "${item.wordLabel}" (${item.durationSeconds}s)'),
      ),
    );
  }

  void _discardRecording() {
    _recordTimer?.cancel();
    setState(() {
      _isRecording = false;
      _elapsedSeconds = 0.0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recording discarded.')),
    );
  }

  void _showMetadataDialog(RecordingItem item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.borders),
        ),
        title: Row(
          children: [
            const Icon(Icons.analytics_outlined, color: AppColors.cyanAccent),
            const SizedBox(width: 10),
            Text('Sample Metadata: ${item.id}'),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _MetaRow(label: 'Target Word Label', value: item.wordLabel),
            _MetaRow(label: 'Participant Alias', value: '${item.participantName} (${item.participantId})'),
            _MetaRow(label: 'Duration', value: '${item.durationSeconds} seconds'),
            _MetaRow(label: 'Sample Rate', value: '${item.sampleRate} Hz (1 kS/s)'),
            _MetaRow(label: 'Recorded Channels', value: item.channels.join(', ')),
            _MetaRow(label: 'Timestamp', value: item.timestamp.toLocal().toString().split('.')[0]),
            const SizedBox(height: 12),
            const StatusBadge(
              label: 'SIMULATED DEMO BENCH RECORDING',
              color: AppColors.warning,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close', style: TextStyle(color: AppColors.cyanAccent)),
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
        final participants = state.participants;
        final allLabels = state.datasets.expand((d) => d.wordLabels).toSet().toList();
        if (allLabels.isEmpty) allLabels.add('HELLO');

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          children: [
            const SectionHeader(
              title: 'Word Recording & Labeling',
              subtitle: 'Acquire paired sEMG and throat contact microphone trials for AI vocabulary training.',
              badge: StatusBadge(
                label: 'DATASET GENERATOR',
                color: AppColors.cyanAccent,
              ),
            ),
            const SizedBox(height: 18),

            // Honest Simulation Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.borders),
              ),
              child: const Row(
                children: [
                  Icon(Icons.sensors_off_rounded, color: AppColors.warning, size: 22),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Hardware Pipeline Notice: Waveform previews below reflect simulated demonstration signals. Real sensor integration will record directly when the ESP32 Bluetooth link is calibrated.',
                      style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Recording Setup Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'RECORDING TRIAL CONFIGURATION',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      // Select Participant
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Participant',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppColors.elevatedSurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borders),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedParticipantId,
                                  isExpanded: true,
                                  dropdownColor: AppColors.cardBackground,
                                  items: participants.map((p) {
                                    return DropdownMenuItem<String>(
                                      value: p.id,
                                      child: Text(
                                        '${p.name} (${p.id})',
                                        style: const TextStyle(color: AppColors.primaryText, fontSize: 13),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) => setState(() => _selectedParticipantId = val),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      // Select Target Word
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Target Word Label',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppColors.elevatedSurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borders),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedTargetWord ?? (allLabels.isNotEmpty ? allLabels.first : 'HELLO'),
                                  isExpanded: true,
                                  dropdownColor: AppColors.cardBackground,
                                  items: allLabels.map((w) {
                                    return DropdownMenuItem<String>(
                                      value: w,
                                      child: Text(
                                        w,
                                        style: const TextStyle(
                                          color: AppColors.cyanAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) => setState(() => _selectedTargetWord = val),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Timer & Waveform Controls
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.elevatedSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isRecording ? AppColors.error : AppColors.borders,
                        width: _isRecording ? 1.5 : 1.0,
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                if (_isRecording)
                                  const StatusDot(color: AppColors.error, size: 10, pulse: true)
                                else
                                  const StatusDot(color: AppColors.secondaryText, size: 10),
                                const SizedBox(width: 8),
                                Text(
                                  _isRecording ? 'RECORDING ACTIVE' : 'STANDBY',
                                  style: TextStyle(
                                    color: _isRecording ? AppColors.error : AppColors.secondaryText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '${_elapsedSeconds.toStringAsFixed(1)}s',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                                color: _isRecording ? AppColors.error : AppColors.primaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Real-Time Waveform Previews
                        // Channel 1: sEMG Waveform
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'CH1: sEMG Muscle Potentials (Simulated mV)',
                            style: TextStyle(color: AppColors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 75,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.mainBackground,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borders),
                          ),
                          child: CustomPaint(
                            painter: LiveWaveformPainter(
                              data: state.semgBuffer,
                              color: AppColors.cyanAccent,
                              showGrid: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Channel 2: Throat Mic Waveform
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'CH2: Throat Microphone Vibration (Simulated ADC)',
                            style: TextStyle(color: AppColors.primaryElectricBlue, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 75,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.mainBackground,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.borders),
                          ),
                          child: CustomPaint(
                            painter: LiveWaveformPainter(
                              data: state.throatMicBuffer,
                              color: AppColors.primaryElectricBlue,
                              showGrid: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Action Buttons
                        Row(
                          children: [
                            if (!_isRecording) ...[
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _startRecording,
                                  icon: const Icon(Icons.fiber_manual_record, color: Colors.white, size: 18),
                                  label: const Text('Start Recording'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.error,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),
                            ] else ...[
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: _stopRecording,
                                  icon: const Icon(Icons.stop, size: 20),
                                  label: const Text('Stop Recording'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.warning,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                ),
                              ),
                            ],
                            if (_elapsedSeconds > 0 && !_isRecording) ...[
                              const SizedBox(width: 10),
                              FilledButton.icon(
                                onPressed: _saveRecording,
                                icon: const Icon(Icons.check, size: 18),
                                label: const Text('Save Sample'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.success,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Discard Trial',
                                icon: const Icon(Icons.delete_outline, color: AppColors.secondaryText),
                                onPressed: _discardRecording,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Recording History List
            const Text(
              'CAPTURED RECORDING SAMPLES',
              style: TextStyle(
                color: AppColors.cyanAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            if (state.recordings.isEmpty)
              const GlowCard(
                child: Center(
                  child: Text(
                    'No recordings captured yet. Perform a trial recording above.',
                    style: TextStyle(color: AppColors.secondaryText),
                  ),
                ),
              )
            else
              ...state.recordings.map((rec) {
                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.cyanAccent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.mic, color: AppColors.cyanAccent, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  rec.wordLabel,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: AppColors.primaryText,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(label: '${rec.durationSeconds}s', color: AppColors.cyanAccent),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${rec.participantName} • ${rec.id} • 1000 Hz',
                              style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'View Metadata',
                        icon: const Icon(Icons.info_outline, size: 18, color: AppColors.secondaryText),
                        onPressed: () => _showMetadataDialog(rec),
                      ),
                      IconButton(
                        tooltip: 'Delete Sample',
                        icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                        onPressed: () => state.deleteRecording(rec.id),
                      ),
                    ],
                  ),
                );
              }),
          ],
        );
      },
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
