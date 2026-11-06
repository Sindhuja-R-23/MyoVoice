import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class HardwareItem {
  final String id;
  final String name;
  final String subtitle;
  final String purpose;
  final String status;
  final Color statusColor;
  final String? assetImage;
  final IconData icon;
  final String technicalNotes;
  final List<String> specifications;
  final bool isPrimary;

  const HardwareItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.purpose,
    required this.status,
    required this.statusColor,
    this.assetImage,
    required this.icon,
    required this.technicalNotes,
    required this.specifications,
    this.isPrimary = true,
  });

  static List<HardwareItem> getProjectHardware() {
    return const [
      HardwareItem(
        id: 'esp32',
        name: 'ESP32 DevKit V1',
        subtitle: 'Dual-core MCU • 240 MHz • BLE 4.2 / Wi-Fi',
        purpose: 'Microcontroller and communication interface.',
        status: 'DISCONNECTED (PROTOTYPE)',
        statusColor: AppColors.muted,
        assetImage: 'assets/hardware/esp32.jpg',
        icon: Icons.memory_rounded,
        technicalNotes:
            'Acts as central controller reading ADC samples from MyoWare 2.0, I2S stream from throat mic, and transmitting BLE telemetry to mobile app.',
        specifications: [
          'Tensilica Xtensa 32-bit LX6 dual-core',
          'Operating Voltage: 3.3V logic (VIN 5V USB)',
          'Clock Speed: 240 MHz, 520 KB SRAM',
          'BLE 4.2 with GATT server for data streaming',
          '12-bit SAR ADC with calibrated attenuation',
        ],
      ),
      HardwareItem(
        id: 'myoware',
        name: 'MyoWare 2.0 sEMG',
        subtitle: 'Surface Electromyography Muscle Sensor',
        purpose: 'Muscle signal acquisition from neck/submental muscles.',
        status: 'HARDWARE TESTED SEPARATELY',
        statusColor: AppColors.success,
        assetImage: 'assets/hardware/myoware.jpg',
        icon: Icons.monitor_heart_rounded,
        technicalNotes:
            'Captures differential biopotential potentials across laryngeal/submental musculature during silent speech attempts. Provides rectified & integrated envelope and raw EMG output.',
        specifications: [
          'Supply Voltage: 3.3V – 5.0V DC',
          'Electrode Contacts: Snap connector for Ag/AgCl hydrogel pads',
          'Adjustable Gain: Single-turn onboard potentiometer',
          'Output Modes: RAW EMG (AC) & ENV EMG (DC envelope)',
          'Reverse polarity and ESD protection onboard',
        ],
      ),
      HardwareItem(
        id: 'throat_mic',
        name: 'Throat Contact Microphone',
        subtitle: 'Piezoelectric / Acoustic Laryngophone',
        purpose: 'Capture throat vibration signals directly from thyroid cartilage.',
        status: 'INTERFACE PENDING VALIDATION',
        statusColor: AppColors.warning,
        assetImage: 'assets/hardware/throat_mic.jpg',
        icon: Icons.mic_external_on_rounded,
        technicalNotes:
            'Immune to ambient acoustic noise. Transduces subglottal acoustic vibrations and mechanical vocal cord movement directly from skin contact on the neck.',
        specifications: [
          'Transducer Type: Dual piezoelectric contact sensor band',
          'Frequency Response: 100 Hz – 8,000 Hz (vocal range)',
          'Impedance: 3.2 kΩ with custom operational amplifier buffer',
          'Noise Rejection: >35 dB environmental acoustic noise reduction',
          'Mounting: Elastic ergonomic neck collar strap',
        ],
      ),
      HardwareItem(
        id: 'max98357a',
        name: 'MAX98357A Audio Amplifier',
        subtitle: 'Class D I2S Mono DAC & Amplifier',
        purpose: 'I2S audio amplification for spoken output.',
        status: 'OUTPUT NOT INTEGRATED',
        statusColor: AppColors.muted,
        assetImage: 'assets/hardware/max98357a.jpg',
        icon: Icons.graphic_eq_rounded,
        technicalNotes:
            'Decodes digital I2S PCM audio directly from ESP32 DMA buffer and drives external speaker with high efficiency and low noise.',
        specifications: [
          'Output Power: 3.2W into 4Ω at 5V, 10% THD',
          'Sample Rates: 8 kHz to 96 kHz automatic detection',
          'Interface: Standard 3-wire I2S (BCLK, LRC, DIN)',
          'Efficiency: 92% Class-D operation',
          'Click and pop reduction circuitry',
        ],
      ),
      HardwareItem(
        id: 'speaker',
        name: 'External Speaker / Transducer',
        subtitle: 'Mini 4Ω 3W Speaker / Bone-Conduction Element',
        purpose: 'Audio output to vocalize recognized speech.',
        status: 'AUDIO PROTOTYPE STAGE',
        statusColor: AppColors.blue,
        assetImage: 'assets/hardware/speaker.jpg',
        icon: Icons.speaker_rounded,
        technicalNotes:
            'Produces clear, natural speech output. Speaker power specifications and impedance must be matched to prevent ESP32 brownouts.',
        specifications: [
          'Impedance: 4 Ω ± 15%',
          'Rated Input Power: 2.0 W (Max 3.0 W)',
          'Resonant Frequency: 450 Hz ± 20%',
          'SPL: 86 ± 3 dB at 0.1W / 0.1m',
          'Form Factor: 31mm compact low-profile neckband enclosure',
        ],
      ),
      HardwareItem(
        id: 'battery',
        name: '3.7V Li-ion Battery & TP4056',
        subtitle: 'Rechargeable 18650 / Li-Po Power Subsystem',
        purpose: 'Portable power supply for standalone neckband operation.',
        status: 'BENCH POWER TESTED',
        statusColor: AppColors.success,
        assetImage: 'assets/hardware/battery.jpg',
        icon: Icons.battery_charging_full_rounded,
        technicalNotes:
            'Regulated down to 3.3V via low-dropout regulator (LDO) to protect analog sEMG acquisition from high-frequency switching noise.',
        specifications: [
          'Cell Chemistry: Lithium-Ion 3.7V nominal (4.2V fully charged)',
          'Capacity: 1200 mAh (approx. 6–8 hours active streaming)',
          'Charger IC: TP4056 with constant-current/constant-voltage algorithm',
          'Protection: Over-charge, over-discharge, over-current cutout',
          'Charging Port: USB Type-C 5V 1A input',
        ],
        isPrimary: false,
      ),
    ];
  }
}
