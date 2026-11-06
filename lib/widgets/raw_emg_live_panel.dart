
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../theme/app_colors.dart';

class RawEmgLivePanel extends StatefulWidget {
  const RawEmgLivePanel({super.key});

  @override
  State<RawEmgLivePanel> createState() => _RawEmgLivePanelState();
}

class _RawEmgLivePanelState extends State<RawEmgLivePanel> {
  static const String apiUrl =
      'http://127.0.0.1:8000/api/v1/history';

  static const int maxPoints = 200;

  Timer? refreshTimer;
  bool fetching = false;
  bool loading = true;
  String? error;

  List<double> emgSamples = [];
  List<double> throatSamples = [];

  @override
  void initState() {
    super.initState();

    fetchLatestData();

    refreshTimer = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => fetchLatestData(),
    );
  }

  Future<void> fetchLatestData() async {
    if (fetching) return;

    fetching = true;

    try {
      final response = await http
          .get(Uri.parse(apiUrl))
          .timeout(const Duration(seconds: 4));

      if (response.statusCode != 200) {
        throw Exception('HTTP ${response.statusCode}');
      }

      final data =
          jsonDecode(response.body) as Map<String, dynamic>;

      final rawSamples = data['samples'] as List<dynamic>;

      final newEmg = <double>[];
      final newThroat = <double>[];

      for (final item in rawSamples) {
        final sample = item as Map<String, dynamic>;

        newEmg.add(
          (sample['emg_env'] as num).toDouble(),
        );

        newThroat.add(
          (sample['throat'] as num).toDouble(),
        );
      }

      final emgWindow = newEmg.length > maxPoints
          ? newEmg.sublist(newEmg.length - maxPoints)
          : newEmg;

      final throatWindow = newThroat.length > maxPoints
          ? newThroat.sublist(newThroat.length - maxPoints)
          : newThroat;

      if (!mounted) return;

      setState(() {
        emgSamples = emgWindow;
        throatSamples = throatWindow;
        loading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    } finally {
      fetching = false;
    }
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    super.dispose();
  }

  Widget signalCard({
    required String title,
    required String subtitle,
    required List<double> samples,
    required Color color,
  }) {
    final minimum = samples.isEmpty
        ? 0.0
        : samples.reduce((a, b) => a < b ? a : b);

    final maximum = samples.isEmpty
        ? 0.0
        : samples.reduce((a, b) => a > b ? a : b);

    final average = samples.isEmpty
        ? 0.0
        : samples.reduce((a, b) => a + b) / samples.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borders),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.primaryText,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.secondaryText,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),

          if (samples.isEmpty)
            const Text(
              'Waiting for sensor readings...',
              style: TextStyle(
                color: AppColors.secondaryText,
              ),
            )
          else ...[
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  'Min: ${minimum.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
                Text(
                  'Max: ${maximum.toStringAsFixed(0)}',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
                Text(
                  'Avg: ${average.toStringAsFixed(1)}',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                  ),
                ),
                Text(
                  '${samples.length} samples',
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              height: 180,
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.elevatedSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: CustomPaint(
                painter: _SignalPainter(
                  samples: samples,
                  color: color,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borders),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.graphic_eq,
                color: AppColors.cyanAccent,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'LIVE ESP32 SENSOR MONITOR',
                  style: TextStyle(
                    color: AppColors.primaryText,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                onPressed: fetchLatestData,
                icon: const Icon(
                  Icons.refresh,
                  color: AppColors.cyanAccent,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        if (loading && emgSamples.isEmpty)
          const Center(
            child: CircularProgressIndicator(),
          )
        else if (error != null && emgSamples.isEmpty)
          Text(
            'Backend error: $error',
            style: const TextStyle(
              color: AppColors.warning,
            ),
          )
        else ...[
          signalCard(
            title: 'Live MyoWare EMG Envelope',
            subtitle: 'Forearm muscle activity | GPIO35 | ADC',
            samples: emgSamples,
            color: AppColors.cyanAccent,
          ),

          const SizedBox(height: 14),

          signalCard(
            title: 'Live Throat Microphone',
            subtitle: 'Throat vibration signal | GPIO36 | ADC',
            samples: throatSamples,
            color: AppColors.primaryElectricBlue,
          ),
        ],

        if (error != null && emgSamples.isNotEmpty)
          Text(
            'Connection warning: $error',
            style: const TextStyle(
              color: AppColors.warning,
              fontSize: 11,
            ),
          ),
      ],
    );
  }
}

class _SignalPainter extends CustomPainter {
  final List<double> samples;
  final Color color;

  _SignalPainter({
    required this.samples,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.length < 2) return;

    final gridPaint = Paint()
      ..color = AppColors.borders
      ..strokeWidth = 0.7;

    for (int i = 1; i < 4; i++) {
      final y = size.height * i / 4;

      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        gridPaint,
      );
    }

    final minValue =
        samples.reduce((a, b) => a < b ? a : b);

    final maxValue =
        samples.reduce((a, b) => a > b ? a : b);

    final range = maxValue - minValue;
    final path = Path();

    for (int i = 0; i < samples.length; i++) {
      final x =
          i * size.width / (samples.length - 1);

      final normalized = range == 0
          ? 0.5
          : (samples[i] - minValue) / range;

      final y = size.height * (1 - normalized);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final signalPaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, signalPaint);
  }

  @override
  bool shouldRepaint(
    covariant _SignalPainter oldDelegate,
  ) {
    return oldDelegate.samples != samples ||
        oldDelegate.color != color;
  }
}
