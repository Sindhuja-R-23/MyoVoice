
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../services/app_state.dart';
import '../../theme/accessibility_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class CommunicationScreen extends StatefulWidget {
  const CommunicationScreen({super.key});

  @override
  State<CommunicationScreen> createState() =>
      _CommunicationScreenState();
}

class _CommunicationScreenState extends State<CommunicationScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _textController =
      TextEditingController();

  late final AnimationController _pulseController;

  static const String _backendUrl = 'http://127.0.0.1:8000';

  static const Map<String, String> _recordings = {
    'Hello': 'hello_16k.wav',
    'Water': 'water_16k.wav',
    'Food': 'food_16k.wav',
    'Help': 'help_16k.wav',
    'Goodbye': 'goodbye_16k.wav',
    'Yes': 'yes_16k.wav',
    'No': 'no_16k.wav',
  };

  bool _audioSending = false;
  String? _selectedWord;

  static const List<String> _quickPhrases = [
    'Hello',
    'I need help',
    'I need water',
    'Thank you',
    'Yes',
    'No',
    'Please wait',
    'I am feeling uncomfortable',
    'I need assistance',
  ];

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _insertPhrase(String phrase) {
    setState(() {
      if (_textController.text.trim().isEmpty) {
        _textController.text = phrase;
      } else {
        _textController.text =
            '${_textController.text.trim()} $phrase';
      }

      _textController.selection = TextSelection.collapsed(
        offset: _textController.text.length,
      );
    });
  }

  void _speak() {
    final text = _textController.text.trim();

    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter or select a message to speak.'),
        ),
      );
      return;
    }

    AppState.instance.speakText(text);
  }

  void _repeatLast() {
    final state = AppState.instance;

    if (state.messages.isNotEmpty) {
      final lastMsg = state.messages.first.text;
      _textController.text = lastMsg;
      state.speakText(lastMsg);
    } else {
      _speak();
    }
  }

  // MANUAL ESP32 WIFI AUDIO PLAYBACK
  Future<void> _playRecording(String word) async {
    if (_audioSending) return;

    setState(() {
      _audioSending = true;
      _selectedWord = word;
    });

    try {
      final fileName = _recordings[word]!;

      final ByteData audioFile =
          await rootBundle.load('assets/audio/$fileName');

      final Uint8List wavBytes = audioFile.buffer.asUint8List(
        audioFile.offsetInBytes,
        audioFile.lengthInBytes,
      );

      // Remove the standard 44-byte WAV header.
      if (wavBytes.length <= 44) {
        throw Exception('Invalid WAV recording');
      }

      final Uint8List pcmBytes = Uint8List.fromList(
        wavBytes.sublist(44),
      );

      final response = await http
          .post(
            Uri.parse('$_backendUrl/api/v1/audio/${word.toLowerCase()}'),
            headers: {
              'Content-Type': 'application/octet-stream',
            },
            body: pcmBytes,
          )
          .timeout(const Duration(seconds: 65));

      if (response.statusCode == 200) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('MyoVoice played: $word'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        throw Exception(
          'Server error ${response.statusCode}: ${response.body}',
        );
      }
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Playback failed: $error'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _audioSending = false;
          _selectedWord = null;
        });
      }
    }
  }

  Widget _buildSpeakerButtons() {
    return GlowCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.speaker_rounded,
                color: AppColors.cyanAccent,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'MANUAL NECKBAND SPEAKER',
                  style: TextStyle(
                    color: AppColors.cyanAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose a word to play its recorded voice through your ESP32 speaker.',
            style: TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 12,
            children: _recordings.keys.map((word) {
              final bool isSelected = _selectedWord == word;

              return SizedBox(
                width: 115,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _audioSending
                      ? null
                      : () => _playRecording(word),
                  icon: Icon(
                    isSelected
                        ? Icons.hourglass_top_rounded
                        : Icons.volume_up_rounded,
                    size: 18,
                  ),
                  label: Text(
                    isSelected ? 'Sending...' : word,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: isSelected
                        ? AppColors.success
                        : AppColors.primaryElectricBlue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (_audioSending) ...[
            const SizedBox(height: 14),
            const LinearProgressIndicator(),
            const SizedBox(height: 6),
            const Text(
              'Sending selected recording to ESP32...',
              style: TextStyle(
                color: AppColors.cyanAccent,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        AppState.instance,
        AccessibilityController.instance,
      ]),
      builder: (context, _) {
        final state = AppState.instance;
        final a11y = AccessibilityController.instance;
        final isSpeaking = state.isSpeaking;
        final baseFontSize = 24.0 * a11y.textScale;

        return ListView(
          padding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 20,
          ),
          children: [
            SectionHeader(
              title: 'Voice Synthesizer',
              subtitle:
                  'Assistive communication interface with vocal output & AI intent recognition.',
              trailing: isSpeaking
                  ? AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, _) => const StatusBadge(
                        label: 'SPEAKING NOW',
                        color: AppColors.cyanAccent,
                        icon: Icons.volume_up,
                      ),
                    )
                  : const StatusBadge(
                      label: 'READY',
                      color: AppColors.success,
                    ),
            ),

            const SizedBox(height: 16),

            // Recognition Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: state.isAiRecognizing
                      ? AppColors.cyanAccent
                      : AppColors.borders,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.psychology_outlined,
                    color: AppColors.cyanAccent,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NECKBAND AI DECODED:',
                          style: TextStyle(
                            color: AppColors.cyanAccent,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '"${state.latestRecognizedWord}"',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryText,
                          ),
                        ),
                        Text(
                          '${(state.recognitionConfidence * 100).toInt()}% match (Simulated)',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        _insertPhrase(state.latestRecognizedWord),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add to Message'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Message Editor
            GlowCard(
              padding: const EdgeInsets.all(18),
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'MESSAGE TO VOCALIZE',
                        style: TextStyle(
                          color: AppColors.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_textController.text.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() => _textController.clear());
                          },
                          child: const Text('Clear'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _textController,
                    minLines: 3,
                    maxLines: 6,
                    style: TextStyle(
                      fontSize: baseFontSize,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryText,
                      height: 1.35,
                    ),
                    decoration: const InputDecoration(
                      hintText:
                          'Tap quick phrases below or type here...',
                      border: InputBorder.none,
                      filled: false,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 56,
                          child: FilledButton.icon(
                            onPressed: isSpeaking ? null : _speak,
                            icon: Icon(
                              isSpeaking
                                  ? Icons.stop_circle_rounded
                                  : Icons.volume_up_rounded,
                            ),
                            label: Text(
                              isSpeaking
                                  ? 'Speaking...'
                                  : 'Speak Message',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: _repeatLast,
                        icon: const Icon(Icons.replay_rounded),
                        label: const Text('Repeat'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Seven Manual Speaker Buttons
            _buildSpeakerButtons(),

            const SizedBox(height: 24),

            const Text(
              'QUICK ASSISTIVE PHRASES',
              style: TextStyle(
                color: AppColors.cyanAccent,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),

            const SizedBox(height: 12),

            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _quickPhrases.map((phrase) {
                final isUrgent = phrase == 'I need help' ||
                    phrase == 'I need assistance' ||
                    phrase == 'I am feeling uncomfortable';

                return ActionChip(
                  avatar: Icon(
                    isUrgent
                        ? Icons.warning_amber_rounded
                        : Icons.chat_bubble_outline,
                    size: 18,
                    color: isUrgent
                        ? AppColors.warning
                        : AppColors.cyanAccent,
                  ),
                  label: Text(
                    phrase,
                    style: TextStyle(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w600,
                      fontSize: 14 *
                          (a11y.textScale > 1.2 ? 1.1 : 1.0),
                    ),
                  ),
                  backgroundColor: AppColors.cardBackground,
                  onPressed: () => _insertPhrase(phrase),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.elevatedSurface.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.borders.withValues(alpha: 0.5),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.secondaryText,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Manual speaker buttons play pre-recorded voice files through the ESP32 Wi-Fi connection. AI recognition remains a separate feature.',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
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
