
import 'package:flutter/material.dart';

import '../services/myovoice_api.dart';
import '../theme/app_colors.dart';
import 'glow_card.dart';

class BackendDashboardSummary extends StatefulWidget {
  const BackendDashboardSummary({super.key});

  @override
  State<BackendDashboardSummary> createState() =>
      _BackendDashboardSummaryState();
}

class _BackendDashboardSummaryState
    extends State<BackendDashboardSummary> {
  late Future<List<Map<String, dynamic>>> dashboardData;

  @override
  void initState() {
    super.initState();
    dashboardData = loadDashboardData();
  }

  Future<List<Map<String, dynamic>>> loadDashboardData() async {
    final api = MyoVoiceApi();

    return Future.wait([
      api.checkHealth(),
      api.getHistory(),
      api.getLatestSignal(),
    ]);
  }

  void refreshData() {
    setState(() {
      dashboardData = loadDashboardData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: dashboardData,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const GlowCard(
            child: Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            ),
          );
        }

        if (snapshot.hasError || !snapshot.hasData) {
          return GlowCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Python Backend Data',
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Backend error: ${snapshot.error}',
                  style: const TextStyle(
                    color: AppColors.warning,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: refreshData,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry connection'),
                ),
              ],
            ),
          );
        }

        final health = snapshot.data![0];
        final history = snapshot.data![1];
        final latest = snapshot.data![2];

        final connected = health['serial_connected'] == true;
        final samples = history['samples'] is List
            ? history['samples'] as List
            : [];

        final signalAvailable = latest['connected'] == true;

        return GlowCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Live Python Backend Data',
                      style: TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: refreshData,
                    tooltip: 'Refresh backend data',
                    icon: const Icon(
                      Icons.refresh,
                      color: AppColors.cyanAccent,
                    ),
                  ),
                ],
              ),
              const Text(
                'Information retrieved directly from FastAPI.',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 18),

              _BackendInfoRow(
                title: 'Python API',
                value: health['status'] == 'ok'
                    ? 'Connected'
                    : 'Unavailable',
                color: health['status'] == 'ok'
                    ? AppColors.success
                    : AppColors.warning,
                icon: Icons.cloud_done_outlined,
              ),

              _BackendInfoRow(
                title: 'ESP32 Serial',
                value: connected ? 'Connected' : 'Disconnected',
                color: connected
                    ? AppColors.success
                    : AppColors.warning,
                icon: Icons.usb_rounded,
              ),

              _BackendInfoRow(
                title: 'Backend Recordings',
                value: '${samples.length}',
                color: AppColors.cyanAccent,
                icon: Icons.graphic_eq_rounded,
              ),

              _BackendInfoRow(
                title: 'AI Model',
                value: 'Not integrated',
                color: AppColors.warning,
                icon: Icons.psychology_outlined,
              ),

              _BackendInfoRow(
                title: 'Latest Signal',
                value: signalAvailable ? 'Received' : 'No Signal',
                color: signalAvailable
                    ? AppColors.success
                    : AppColors.muted,
                icon: Icons.sensors,
              ),

              if (signalAvailable) ...[
                const Divider(
                  color: AppColors.borders,
                  height: 24,
                ),
                const Text(
                  'Latest Signal Details',
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                _SignalValue(
                  label: 'Throat',
                  value: latest['throat'],
                ),
                _SignalValue(
                  label: 'EMG Envelope',
                  value: latest['emg_env'],
                ),
                _SignalValue(
                  label: 'EMG Raw',
                  value: latest['emg_raw'],
                ),
              ],

              const SizedBox(height: 8),
              const Text(
                'Live values are retrieved from the ESP32 serial sensor stream.',
                style: TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SignalValue extends StatelessWidget {
  final String label;
  final dynamic value;

  const _SignalValue({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
              ),
            ),
          ),
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.cyanAccent,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackendInfoRow extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const _BackendInfoRow({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
