import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../theme/app_colors.dart';
import '../../widgets/glow_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_badge.dart';
import '../../widgets/waveform_painter.dart';

class SensorMonitorScreen extends StatelessWidget {
  const SensorMonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final state = AppState.instance;
        final isMonitoring = state.isMonitoringActive;
        final isHardwareLive = state.connectionStatus == DeviceConnectionStatus.connected;

        return ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          children: [
            SectionHeader(
              title: 'Live Sensor Oscilloscope',
              subtitle: 'Continuous dual-channel visualization of laryngeal muscle biopotentials & acoustic vibrations.',
              trailing: Row(
                children: [
                  StatusDot(
                    color: isMonitoring ? AppColors.success : AppColors.muted,
                    size: 10,
                    pulse: isMonitoring,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isMonitoring ? 'LIVE STREAMING' : 'PAUSED',
                    style: TextStyle(
                      color: isMonitoring ? AppColors.success : AppColors.muted,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Prominent Data Source Identification Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isHardwareLive ? AppColors.success : AppColors.cyanAccent,
                  width: 1.2,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isHardwareLive ? Icons.sensors_rounded : Icons.science_outlined,
                    color: isHardwareLive ? AppColors.success : AppColors.cyanAccent,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isHardwareLive ? 'SOURCE: LIVE HARDWARE DATA' : 'SOURCE: SIMULATED DEMONSTRATION DATA',
                          style: TextStyle(
                            color: isHardwareLive ? AppColors.success : AppColors.cyanAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isHardwareLive
                              ? 'ESP32 BLE streaming live ADC telemetry at 1000 Hz'
                              : 'Real-time mathematical waveform synthesis modeling speech bursts & throat vibrations.',
                          style: const TextStyle(color: AppColors.secondaryText, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Channel 1: sEMG Waveform Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.monitor_heart_outlined, color: AppColors.cyanAccent, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Channel 1: MyoWare 2.0 sEMG',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ],
                      ),
                      StatusBadge(
                        label: isHardwareLive ? 'LIVE ADC' : 'SIMULATED (±1.5 mV)',
                        color: AppColors.cyanAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Surface Electromyography • Differential submental laryngeal muscle potential',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
                  ),
                  const SizedBox(height: 14),

                  // Waveform Container
                  Container(
                    height: 130,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.mainBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borders),
                    ),
                    child: CustomPaint(
                      painter: LiveWaveformPainter(
                        data: state.semgBuffer,
                        color: AppColors.cyanAccent,
                        showGrid: true,
                        fillUnder: true,
                        strokeWidth: 2.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Signal Telemetry Strip
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _OscilloscopeStat(label: 'Peak-to-Peak', value: '1.42 mV'),
                      _OscilloscopeStat(label: 'Noise Floor', value: '-48 dB'),
                      _OscilloscopeStat(label: 'Bandwidth', value: '20–450 Hz'),
                      _OscilloscopeStat(label: 'Sampling', value: '1,000 Hz'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Channel 2: Throat Microphone Waveform Card
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.mic_external_on_rounded, color: AppColors.primaryElectricBlue, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Channel 2: Throat Contact Microphone',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryText,
                            ),
                          ),
                        ],
                      ),
                      StatusBadge(
                        label: isHardwareLive ? 'LIVE PIEZO' : 'SIMULATED (ADC)',
                        color: AppColors.primaryElectricBlue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Piezo Contact Vibration • Acoustic skin transmission at thyroid cartilage',
                    style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
                  ),
                  const SizedBox(height: 14),

                  // Waveform Container
                  Container(
                    height: 130,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.mainBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borders),
                    ),
                    child: CustomPaint(
                      painter: LiveWaveformPainter(
                        data: state.throatMicBuffer,
                        color: AppColors.primaryElectricBlue,
                        showGrid: true,
                        fillUnder: true,
                        strokeWidth: 2.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Signal Telemetry Strip
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _OscilloscopeStat(label: 'Signal Energy', value: '0.68 RMS'),
                      _OscilloscopeStat(label: 'Fundamental F0', value: '142 Hz'),
                      _OscilloscopeStat(label: 'Dynamic Range', value: '62 dB'),
                      _OscilloscopeStat(label: 'Sampling', value: '1,000 Hz'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Oscilloscope Interactive Controls (Pause, Resume, Clear, Gain)
            GlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'OSCILLOSCOPE CONTROLS & CALIBRATION',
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
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => state.toggleMonitoring(),
                          icon: Icon(isMonitoring ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 20),
                          label: Text(isMonitoring ? 'Pause Oscilloscope' : 'Resume Oscilloscope'),
                          style: FilledButton.styleFrom(
                            backgroundColor: isMonitoring ? AppColors.warning : AppColors.primaryElectricBlue,
                            foregroundColor: isMonitoring ? Colors.black : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: () => state.clearBuffers(),
                        icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                        label: const Text('Clear Buffers'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.secondaryText,
                          side: const BorderSide(color: AppColors.borders),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: AppColors.borders, height: 1),
                  const SizedBox(height: 14),

                  // Analog Gain Adjustment Slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Signal Gain Multiplier', style: TextStyle(color: AppColors.primaryText, fontSize: 13)),
                      Text('${state.sensorGain.toStringAsFixed(1)}x', style: const TextStyle(color: AppColors.cyanAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  Slider(
                    value: state.sensorGain,
                    min: 0.5,
                    max: 3.0,
                    divisions: 5,
                    activeColor: AppColors.cyanAccent,
                    inactiveColor: AppColors.borders,
                    onChanged: (val) => state.setSensorGain(val),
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

class _OscilloscopeStat extends StatelessWidget {
  final String label;
  final String value;

  const _OscilloscopeStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(color: AppColors.secondaryText, fontSize: 9, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: AppColors.primaryText, fontSize: 11, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}
