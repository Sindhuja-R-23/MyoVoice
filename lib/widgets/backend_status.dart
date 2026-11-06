
import 'package:flutter/material.dart';
import '../services/myovoice_api.dart';

class BackendStatus extends StatefulWidget {
  const BackendStatus({super.key});

  @override
  State<BackendStatus> createState() => _BackendStatusState();
}

class _BackendStatusState extends State<BackendStatus> {
  bool? isConnected;

  @override
  void initState() {
    super.initState();
    checkConnection();
  }

  Future<void> checkConnection() async {
    try {
      final result = await MyoVoiceApi().checkHealth();

      if (!mounted) return;

      setState(() {
        isConnected = result['status'] == 'ok';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isConnected = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = isConnected == null
        ? Colors.orange
        : isConnected!
            ? Colors.greenAccent
            : Colors.redAccent;

    final message = isConnected == null
        ? 'Checking backend...'
        : isConnected!
            ? 'Python Backend Connected'
            : 'Python Backend Offline';

    return InkWell(
      onTap: checkConnection,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: color.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.circle, color: color, size: 10),
            const SizedBox(width: 10),
            Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 10),
            Icon(Icons.refresh, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}
