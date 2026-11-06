import 'package:flutter/material.dart';
import '../../theme/accessibility_controller.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class AccessibilitySettingsScreen extends StatelessWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AccessibilityController.instance,
      builder: (context, _) {
        final a11y = AccessibilityController.instance;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            const SectionHeader(
              title: 'Accessibility & Voice',
              subtitle: 'Tailor visual clarity, touch ergonomics, and synthetic speech characteristics.',
              badge: StatusBadge(
                label: 'A11Y CONTROLS',
                color: AppColors.cyanAccent,
              ),
            ),
            const SizedBox(height: 18),

            // Visual Clarity & Contrast Section
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'VISUAL ACCESSIBILITY',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Text Size Scaling
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Text Size Scaling', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                          Text('Increase font size for improved legibility', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                        ],
                      ),
                      Text('${(a11y.textScale * 100).toInt()}%', style: const TextStyle(color: AppColors.cyanAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: a11y.textScale,
                    min: 1.0,
                    max: 1.5,
                    divisions: 2,
                    label: '${(a11y.textScale * 100).toInt()}%',
                    activeColor: AppColors.cyanAccent,
                    inactiveColor: AppColors.borders,
                    onChanged: (val) => a11y.setTextScale(val),
                  ),
                  const SizedBox(height: 8),

                  const Divider(color: AppColors.borders, height: 1),

                  // High Contrast Mode
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('High Contrast Outlines', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Sharpen card borders and suppress background glows for maximum contrast', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    value: a11y.highContrast,
                    activeThumbColor: AppColors.cyanAccent,
                    onChanged: (val) => a11y.setHighContrast(val),
                  ),

                  const Divider(color: AppColors.borders, height: 1),

                  // Reduced Motion
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reduced Motion Preference', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Disable floating background light animations for vestibular comfort', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    value: a11y.reducedMotion,
                    activeThumbColor: AppColors.cyanAccent,
                    onChanged: (val) => a11y.setReducedMotion(val),
                  ),

                  const Divider(color: AppColors.borders, height: 1),

                  // Large Touch Targets
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Enlarged Touch Targets', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Expands buttons to 64dp minimum target size for motor ease', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                    value: a11y.largeTouchTargets,
                    activeThumbColor: AppColors.cyanAccent,
                    onChanged: (val) => a11y.setLargeTouchTargets(val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Voice & Speech Synthesis Controls
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'VOICE & SPEECH SYNTHESIS',
                    style: TextStyle(
                      color: AppColors.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Speech Rate Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Speech Speed (Rate)', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                          Text('Pace of vocalized speech output', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                        ],
                      ),
                      Text('${a11y.speechRate.toStringAsFixed(1)}x', style: const TextStyle(color: AppColors.cyanAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: a11y.speechRate,
                    min: 0.5,
                    max: 2.0,
                    divisions: 6,
                    label: '${a11y.speechRate}x',
                    activeColor: AppColors.primaryElectricBlue,
                    inactiveColor: AppColors.borders,
                    onChanged: (val) => a11y.setSpeechRate(val),
                  ),
                  const SizedBox(height: 8),

                  const Divider(color: AppColors.borders, height: 1),

                  // Speech Volume Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Speaker Volume', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                          Text('Master output gain to neckband / device', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                        ],
                      ),
                      Text('${(a11y.speechVolume * 100).toInt()}%', style: const TextStyle(color: AppColors.cyanAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: a11y.speechVolume,
                    min: 0.1,
                    max: 1.0,
                    divisions: 9,
                    label: '${(a11y.speechVolume * 100).toInt()}%',
                    activeColor: AppColors.primaryElectricBlue,
                    inactiveColor: AppColors.borders,
                    onChanged: (val) => a11y.setSpeechVolume(val),
                  ),
                  const SizedBox(height: 8),

                  const Divider(color: AppColors.borders, height: 1),

                  // Preferred Language Dropdown
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Preferred Language', style: TextStyle(color: AppColors.primaryText, fontSize: 14, fontWeight: FontWeight.w600)),
                            Text('Voice pronunciation phoneme set', style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                          ],
                        ),
                        DropdownButton<String>(
                          value: a11y.preferredLanguage,
                          dropdownColor: AppColors.cardBackground,
                          items: const [
                            DropdownMenuItem(value: 'English (US)', child: Text('English (US)', style: TextStyle(color: AppColors.cyanAccent))),
                            DropdownMenuItem(value: 'English (UK)', child: Text('English (UK)', style: TextStyle(color: AppColors.cyanAccent))),
                            DropdownMenuItem(value: 'Spanish (ES)', child: Text('Spanish (ES)', style: TextStyle(color: AppColors.cyanAccent))),
                            DropdownMenuItem(value: 'French (FR)', child: Text('French (FR)', style: TextStyle(color: AppColors.cyanAccent))),
                            DropdownMenuItem(value: 'German (DE)', child: Text('German (DE)', style: TextStyle(color: AppColors.cyanAccent))),
                            DropdownMenuItem(value: 'Hindi (IN)', child: Text('Hindi (IN)', style: TextStyle(color: AppColors.cyanAccent))),
                          ],
                          onChanged: (val) {
                            if (val != null) a11y.setPreferredLanguage(val);
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Reset Settings Button
            Center(
              child: TextButton.icon(
                onPressed: () => a11y.resetToDefaults(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reset All Preferences to Defaults'),
                style: TextButton.styleFrom(foregroundColor: AppColors.secondaryText),
              ),
            ),
          ],
        );
      },
    );
  }
}
