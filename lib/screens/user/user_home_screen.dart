import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/waveform_painter.dart';

class UserHomeScreen extends StatelessWidget {
  final void Function(int index)? onNavigateTab;

  const UserHomeScreen({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final isConnected = state.connectionStatus == DeviceConnectionStatus.connected;
        final recentMessages = state.messages.take(3).toList();

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            // Welcome Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome Back',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryText,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Your Voice, Your Words.',
                        style: TextStyle(
                          color: AppColors.cyanAccent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryElectricBlue.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.record_voice_over_rounded,
                      color: AppColors.cyanAccent, size: 24),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Large High-Visibility Communication CTA Card
            GlowCard(
              padding: const EdgeInsets.all(20),
              glowColor: AppColors.primaryElectricBlue,
              elevated: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primaryElectricBlue, AppColors.cyanAccent],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Speak Out Loud',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primaryText,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Tap quick phrases or type messages with speech output',
                              style: TextStyle(color: AppColors.secondaryText, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: () {
                        if (onNavigateTab != null) {
                          onNavigateTab!(1); // navigate to Communication tab
                        }
                      },
                      icon: const Icon(Icons.record_voice_over, size: 20),
                      label: const Text(
                        'Open Communication Screen',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryElectricBlue,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Neckband Device Connection Card
            GlowCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (isConnected ? AppColors.success : AppColors.muted)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isConnected ? Icons.bluetooth_connected : Icons.bluetooth_disabled,
                      color: isConnected ? AppColors.success : AppColors.secondaryText,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isConnected ? 'MyoVoice Neckband Active' : 'Neckband Disconnected',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isConnected
                              ? 'Battery: ${state.batteryLevel}% • RSSI: ${state.rssi} dBm'
                              : 'Tap to configure Bluetooth link with your neckband.',
                          style: const TextStyle(color: AppColors.secondaryText, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge(
                    label: isConnected ? 'ONLINE' : 'OFFLINE',
                    color: isConnected ? AppColors.success : AppColors.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Sensor Overview Section
            const Text(
              'LIVE SENSOR PREVIEW',
              style: TextStyle(
                color: AppColors.cyanAccent,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: GlowCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'sEMG Muscle',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.primaryText,
                              ),
                            ),
                            StatusBadge(label: 'DEMO', color: AppColors.cyanAccent),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 55,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.mainBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.borders),
                          ),
                          child: CustomPaint(
                            painter: LiveWaveformPainter(
                              data: state.semgBuffer,
                              color: AppColors.cyanAccent,
                              showGrid: false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GlowCard(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Throat Mic',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: AppColors.primaryText,
                              ),
                            ),
                            StatusBadge(label: 'DEMO', color: AppColors.primaryElectricBlue),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 55,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: AppColors.mainBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.borders),
                          ),
                          child: CustomPaint(
                            painter: LiveWaveformPainter(
                              data: state.throatMicBuffer,
                              color: AppColors.primaryElectricBlue,
                              showGrid: false,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // Quick Phrases Grid
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'QUICK PHRASES',
                  style: TextStyle(
                    color: AppColors.cyanAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    if (onNavigateTab != null) onNavigateTab!(1);
                  },
                  child: const Text('View All', style: TextStyle(color: AppColors.cyanAccent, fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 6),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                'Hello',
                'I need help',
                'I need water',
                'Thank you',
              ].map((phrase) {
                return ActionChip(
                  avatar: const Icon(Icons.volume_up, size: 16, color: AppColors.cyanAccent),
                  label: Text(phrase, style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w600)),
                  backgroundColor: AppColors.cardBackground,
                  side: const BorderSide(color: AppColors.borders),
                  onPressed: () {
                    state.speakText(phrase);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Speaking: "$phrase"')),
                    );
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // Recent Messages List
            if (recentMessages.isNotEmpty) ...[
              const Text(
                'RECENTLY SPOKEN MESSAGES',
                style: TextStyle(
                  color: AppColors.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 10),
              ...recentMessages.map((msg) {
                return GlowCard(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.chat_bubble_outline, size: 18, color: AppColors.secondaryText),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          msg.text,
                          style: const TextStyle(color: AppColors.primaryText, fontSize: 13),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Speak again',
                        icon: const Icon(Icons.volume_up_outlined, size: 20, color: AppColors.cyanAccent),
                        onPressed: () => state.speakText(msg.text),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}
