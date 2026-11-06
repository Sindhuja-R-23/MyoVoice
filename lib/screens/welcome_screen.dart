
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../widgets/glow_card.dart';
import '../widgets/myovoice_logo.dart';
import '../widgets/backend_status.dart';
import 'admin/admin_login_screen.dart';
import 'user/user_shell.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 32,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(height: 10),

                  const MyoVoiceLogo(
                    size: 96,
                    showText: true,
                    animated: true,
                  ),

                  const SizedBox(height: 18),

                  // Python Backend Connection Status
                  const BackendStatus(),

                  const SizedBox(height: 30),

                  Align(
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        const Text(
                          'Select Workspace',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryElectricBlue
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'ROLE',
                            style: TextStyle(
                              color: AppColors.cyanAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  _WorkspaceCard(
                    icon: Icons.record_voice_over_rounded,
                    title: 'User Communication',
                    subtitle:
                        'Communicate using recognized text and speech output.',
                    badgeText: 'PRIMARY WORKSPACE',
                    badgeColor: AppColors.cyanAccent,
                    glowColor: AppColors.cyanAccent,
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (
                            context,
                            animation,
                            secondaryAnimation,
                          ) =>
                              const UserShell(),
                          transitionsBuilder: (
                            context,
                            animation,
                            secondaryAnimation,
                            child,
                          ) =>
                              FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                          transitionDuration:
                              const Duration(milliseconds: 300),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  _WorkspaceCard(
                    icon: Icons.admin_panel_settings_rounded,
                    title: 'Developer Admin',
                    subtitle:
                        'Manage participants, datasets, devices and AI models.',
                    badgeText: 'CLINICAL & RESEARCH',
                    badgeColor: AppColors.primaryElectricBlue,
                    glowColor: AppColors.primaryElectricBlue,
                    onTap: () {
                      Navigator.push(
                        context,
                        PageRouteBuilder(
                          pageBuilder: (
                            context,
                            animation,
                            secondaryAnimation,
                          ) =>
                              const AdminLoginScreen(),
                          transitionsBuilder: (
                            context,
                            animation,
                            secondaryAnimation,
                            child,
                          ) =>
                              FadeTransition(
                            opacity: animation,
                            child: child,
                          ),
                          transitionDuration:
                              const Duration(milliseconds: 300),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 32),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground
                          .withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.borders.withValues(alpha: 0.5),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 14,
                          color: AppColors.secondaryText,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Prototype Build • Demonstrates real-time sensor processing pipeline',
                            style: TextStyle(
                              color: AppColors.secondaryText,
                              fontSize: 11,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkspaceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeText;
  final Color badgeColor;
  final Color glowColor;
  final VoidCallback onTap;

  const _WorkspaceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.badgeColor,
    required this.glowColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlowCard(
      padding: const EdgeInsets.all(20),
      onTap: onTap,
      glowColor: glowColor,
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  badgeColor.withValues(alpha: 0.25),
                  AppColors.elevatedSurface,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.45),
              ),
            ),
            child: Icon(
              icon,
              color: badgeColor,
              size: 30,
            ),
          ),

          const SizedBox(width: 18),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.elevatedSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.borders,
              ),
            ),
            child: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.cyanAccent,
            ),
          ),
        ],
      ),
    );
  }
}

