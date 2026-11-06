import 'package:flutter/material.dart';
import '../../models/hardware_item.dart';
import '../../theme/app_colors.dart';
import '../../widgets/hardware_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final hardwareList = HardwareItem.getProjectHardware();
    final primaryList = hardwareList.where((h) => h.isPrimary).toList();
    final accessoryList = hardwareList.where((h) => !h.isPrimary).toList();

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      children: [
        const SectionHeader(
          title: 'Hardware & Devices Gallery',
          subtitle: 'Genuine components and sensors comprising the MyoVoice assistive neckband prototype.',
          badge: StatusBadge(
            label: 'PHYSICAL BENCH ASSETS',
            color: AppColors.cyanAccent,
          ),
        ),
        const SizedBox(height: 18),

        // Asset Authenticity Notice
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borders),
          ),
          child: const Row(
            children: [
              Icon(Icons.photo_library_outlined, color: AppColors.cyanAccent, size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Asset Verification: The component photographs shown below are sourced directly from the local project laboratory bench and accurately represent the target hardware assembly.',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 11, height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),

        const Text(
          'PRIMARY SYSTEM HARDWARE (5 CORE MODULES)',
          style: TextStyle(
            color: AppColors.cyanAccent,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 14),

        ...primaryList.map((item) => HardwareCard(item: item)),

        if (accessoryList.isNotEmpty) ...[
          const SizedBox(height: 18),
          const Text(
            'POWER & ANCILLARY SUBSYSTEMS',
            style: TextStyle(
              color: AppColors.cyanAccent,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 14),
          ...accessoryList.map((item) => HardwareCard(item: item)),
        ],
      ],
    );
  }
}
