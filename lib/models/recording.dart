class RecordingItem {
  final String id;
  final String participantId;
  final String participantName;
  final String wordLabel;
  final double durationSeconds;
  final DateTime timestamp;
  final bool isSimulated;
  final List<String> channels;
  final int sampleRate;

  const RecordingItem({
    required this.id,
    required this.participantId,
    required this.participantName,
    required this.wordLabel,
    required this.durationSeconds,
    required this.timestamp,
    this.isSimulated = true,
    this.channels = const ['sEMG (Ch1)', 'Throat Mic (Ch2)'],
    this.sampleRate = 1000,
  });
}
