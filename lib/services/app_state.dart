import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/participant.dart';
import '../models/dataset.dart';
import '../models/recording.dart';
import '../models/message_item.dart';

enum DeviceConnectionStatus {
  disconnected,
  scanning,
  connecting,
  connected,
  error,
}

class AppState extends ChangeNotifier {
  static final AppState instance = AppState._internal();
  AppState._internal() {
    _initDefaultData();
    _startSignalGenerator();
  }

  // ==========================================
  // PARTICIPANTS STATE
  // ==========================================
  final List<Participant> _participants = [];
  List<Participant> get participants => List.unmodifiable(_participants);

  void addParticipant(String name, {int? age, String? notes}) {
    final nextNum = _participants.length + 1;
    final id = 'MV-${nextNum.toString().padLeft(3, '0')}';
    _participants.add(
      Participant(
        id: id,
        name: name,
        age: age,
        notes: notes,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void updateParticipant(String id, {required String name, int? age, String? notes}) {
    final index = _participants.indexWhere((p) => p.id == id);
    if (index != -1) {
      _participants[index] = _participants[index].copyWith(
        name: name,
        age: age,
        notes: notes,
      );
      notifyListeners();
    }
  }

  void deleteParticipant(String id) {
    _participants.removeWhere((p) => p.id == id);
    notifyListeners();
  }

  // ==========================================
  // DATASET STATE
  // ==========================================
  final List<DatasetModel> _datasets = [];
  List<DatasetModel> get datasets => List.unmodifiable(_datasets);

  void addDataset(String name, String description, List<String> labels) {
    final id = 'DS-${(_datasets.length + 1).toString().padLeft(3, '0')}';
    _datasets.add(
      DatasetModel(
        id: id,
        name: name,
        description: description,
        wordLabels: labels,
        sampleCount: labels.length * 15,
        status: 'Ready for Preprocessing',
        qualityScore: 92.4,
        formatInfo: 'Time-series CSV • 1000 Hz dual-channel sEMG & Throat Mic',
        lastUpdated: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void addWordLabelToDataset(String datasetId, String label) {
    final index = _datasets.indexWhere((d) => d.id == datasetId);
    if (index != -1) {
      final dataset = _datasets[index];
      final normalized = label.trim().toUpperCase();
      if (!dataset.wordLabels.contains(normalized)) {
        final updatedLabels = List<String>.from(dataset.wordLabels)..add(normalized);
        _datasets[index] = dataset.copyWith(
          wordLabels: updatedLabels,
          sampleCount: dataset.sampleCount + 10,
          lastUpdated: DateTime.now(),
        );
        notifyListeners();
      }
    }
  }

  void removeWordLabelFromDataset(String datasetId, String label) {
    final index = _datasets.indexWhere((d) => d.id == datasetId);
    if (index != -1) {
      final dataset = _datasets[index];
      final updatedLabels = List<String>.from(dataset.wordLabels)..remove(label);
      _datasets[index] = dataset.copyWith(
        wordLabels: updatedLabels,
        sampleCount: max(0, dataset.sampleCount - 10),
        lastUpdated: DateTime.now(),
      );
      notifyListeners();
    }
  }

  // ==========================================
  // RECORDINGS STATE
  // ==========================================
  final List<RecordingItem> _recordings = [];
  List<RecordingItem> get recordings => List.unmodifiable(_recordings);

  void addRecording(RecordingItem item) {
    _recordings.insert(0, item);
    notifyListeners();
  }

  void deleteRecording(String id) {
    _recordings.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  // ==========================================
  // COMMUNICATION & MESSAGE HISTORY
  // ==========================================
  final List<MessageItem> _messages = [];
  List<MessageItem> get messages => List.unmodifiable(_messages);

  bool _isSpeaking = false;
  bool get isSpeaking => _isSpeaking;
  String? _currentlySpeakingText;
  String? get currentlySpeakingText => _currentlySpeakingText;

  Timer? _ttsTimer;

  Future<void> speakText(String text) async {
    final cleanText = text.trim();
    if (cleanText.isEmpty) return;

    _ttsTimer?.cancel();
    _isSpeaking = true;
    _currentlySpeakingText = cleanText;
    notifyListeners();

    // Insert into history
    final existingIdx = _messages.indexWhere((m) => m.text == cleanText);
    if (existingIdx != -1) {
      _messages.removeAt(existingIdx);
    }
    _messages.insert(
      0,
      MessageItem(
        id: 'MSG-${DateTime.now().millisecondsSinceEpoch}',
        text: cleanText,
        timestamp: DateTime.now(),
        isSpoken: true,
      ),
    );

    // Realistic speech duration calculation (roughly 140ms per word + base 1.2s)
    final words = cleanText.split(' ').length;
    final durationMs = (1200 + words * 160).clamp(1500, 5000);

    _ttsTimer = Timer(Duration(milliseconds: durationMs), () {
      _isSpeaking = false;
      _currentlySpeakingText = null;
      notifyListeners();
    });

    notifyListeners();
  }

  void stopSpeaking() {
    _ttsTimer?.cancel();
    _isSpeaking = false;
    _currentlySpeakingText = null;
    notifyListeners();
  }

  void deleteMessage(String id) {
    _messages.removeWhere((m) => m.id == id);
    notifyListeners();
  }

  void toggleFavoriteMessage(String id) {
    final idx = _messages.indexWhere((m) => m.id == id);
    if (idx != -1) {
      _messages[idx] = _messages[idx].copyWith(isFavorite: !_messages[idx].isFavorite);
      notifyListeners();
    }
  }

  void clearMessageHistory() {
    _messages.clear();
    notifyListeners();
  }

  // ==========================================
  // AI RECOGNIZED WORD STREAM (Simulated AI preview)
  // ==========================================
  String _latestRecognizedWord = 'HELLO';
  double _recognitionConfidence = 0.94;
  bool _isAiRecognizing = false;

  String get latestRecognizedWord => _latestRecognizedWord;
  double get recognitionConfidence => _recognitionConfidence;
  bool get isAiRecognizing => _isAiRecognizing;

  void triggerAiRecognitionSimulation(String word, double confidence) {
    _isAiRecognizing = true;
    _latestRecognizedWord = word;
    _recognitionConfidence = confidence;
    notifyListeners();

    Timer(const Duration(milliseconds: 600), () {
      _isAiRecognizing = false;
      notifyListeners();
    });
  }

  // ==========================================
  // DEVICE CONNECTION STATE
  // ==========================================
  DeviceConnectionStatus _connectionStatus = DeviceConnectionStatus.disconnected;
  final String _deviceName = 'MyoVoice-ESP32-BLE';
  final String _deviceMac = '78:E3:6D:1A:4C:90';
  int _batteryLevel = 88;
  int _rssi = -68;
  final int _packetsPerSecond = 120;
  String? _connectionError;

  DeviceConnectionStatus get connectionStatus => _connectionStatus;
  String get deviceName => _deviceName;
  String get deviceMac => _deviceMac;
  int get batteryLevel => _batteryLevel;
  int get rssi => _rssi;
  int get packetsPerSecond => _packetsPerSecond;
  String? get connectionError => _connectionError;

  Timer? _connectionTimer;

  void startDeviceScanAndConnect() {
    if (_connectionStatus == DeviceConnectionStatus.connected) return;

    _connectionTimer?.cancel();
    _connectionStatus = DeviceConnectionStatus.scanning;
    _connectionError = null;
    notifyListeners();

    _connectionTimer = Timer(const Duration(milliseconds: 1400), () {
      _connectionStatus = DeviceConnectionStatus.connecting;
      notifyListeners();

      _connectionTimer = Timer(const Duration(milliseconds: 1600), () {
        _connectionStatus = DeviceConnectionStatus.connected;
        _batteryLevel = 88 + Random().nextInt(8);
        _rssi = -64 - Random().nextInt(10);
        notifyListeners();
      });
    });
  }

  void disconnectDevice() {
    _connectionTimer?.cancel();
    _connectionStatus = DeviceConnectionStatus.disconnected;
    _connectionError = null;
    notifyListeners();
  }

  void simulateConnectionError() {
    _connectionTimer?.cancel();
    _connectionStatus = DeviceConnectionStatus.error;
    _connectionError = 'BLE connection timed out: Target device not responding on advertising channel.';
    notifyListeners();
  }

  // ==========================================
  // LIVE SENSOR MONITORING BUFFER
  // ==========================================
  bool _isMonitoringActive = true;
  double _sensorGain = 1.0;
  int _samplingRate = 1000;
  final List<double> _semgBuffer = List.filled(140, 0.0, growable: true);
  final List<double> _throatMicBuffer = List.filled(140, 0.0, growable: true);
  double _phase = 0.0;
  Timer? _signalTimer;

  bool get isMonitoringActive => _isMonitoringActive;
  double get sensorGain => _sensorGain;
  int get samplingRate => _samplingRate;
  List<double> get semgBuffer => List.unmodifiable(_semgBuffer);
  List<double> get throatMicBuffer => List.unmodifiable(_throatMicBuffer);

  void toggleMonitoring() {
    _isMonitoringActive = !_isMonitoringActive;
    notifyListeners();
  }

  void clearBuffers() {
    for (int i = 0; i < _semgBuffer.length; i++) {
      _semgBuffer[i] = 0.0;
      _throatMicBuffer[i] = 0.0;
    }
    notifyListeners();
  }

  void setSensorGain(double gain) {
    _sensorGain = gain;
    notifyListeners();
  }

  void setSamplingRate(int rate) {
    _samplingRate = rate;
    notifyListeners();
  }

  void stopSignalGenerator() {
    _signalTimer?.cancel();
    _signalTimer = null;
  }

  void startSignalGenerator() {
    if (_signalTimer != null) return;
    _startSignalGenerator();
  }

  void _startSignalGenerator() {
    final random = Random();
    _signalTimer?.cancel();
    _signalTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      if (!_isMonitoringActive) return;

      _phase += 0.12;
      if (_phase > 2 * pi) _phase -= 2 * pi;

      // Realistic burst electromyography simulation
      final emgNoise = (random.nextDouble() - 0.5) * 0.18;
      final emgBurst = sin(_phase * 3.4) * 0.42 * sin(_phase * 0.6).abs();
      final emgVal = ((emgBurst + emgNoise) * _sensorGain).clamp(-1.0, 1.0);

      // Throat contact microphone (acoustic vocal cord vibrations)
      final micNoise = (random.nextDouble() - 0.5) * 0.12;
      final micTone = sin(_phase * 7.2) * 0.35 + sin(_phase * 14.8) * 0.22;
      final micVal = ((micTone + micNoise) * _sensorGain).clamp(-1.0, 1.0);

      _semgBuffer.removeAt(0);
      _semgBuffer.add(emgVal);

      _throatMicBuffer.removeAt(0);
      _throatMicBuffer.add(micVal);

      notifyListeners();
    });
  }

  // ==========================================
  // INITIAL DEFAULT DATA
  // ==========================================
  void _initDefaultData() {
    // Participants
    _participants.addAll([
      Participant(
        id: 'MV-001',
        name: 'Participant Alpha',
        age: 34,
        notes: 'Mild dysarthria post-stroke. Right laryngeal surface electrode placement.',
        createdAt: DateTime.now().subtract(const Duration(days: 12)),
      ),
      Participant(
        id: 'MV-002',
        name: 'Participant Beta',
        age: 48,
        notes: 'ALS study volunteer. Strong submental sEMG activation signals.',
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      Participant(
        id: 'MV-003',
        name: 'Participant Gamma',
        age: 27,
        notes: 'Healthy control baseline calibration. Standard neckband fit.',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ]);

    // Datasets
    _datasets.addAll([
      DatasetModel(
        id: 'DS-001',
        name: 'Core Vocabulary v1',
        description: 'Everyday communication phrases and essential assist requests.',
        wordLabels: ['HELLO', 'THANK YOU', 'YES', 'NO', 'PLEASE WAIT', 'I NEED HELP'],
        sampleCount: 180,
        status: 'Ready for Preprocessing',
        qualityScore: 94.8,
        formatInfo: 'CSV • 1000 Hz dual-channel sEMG & Throat Mic',
        lastUpdated: DateTime.now().subtract(const Duration(days: 1)),
      ),
      DatasetModel(
        id: 'DS-002',
        name: 'Emergency & Urgent Needs',
        description: 'Priority safety and medical comfort vocalizations.',
        wordLabels: ['I NEED HELP', 'WATER', 'ASSISTANCE', 'PAIN', 'CALL NURSE'],
        sampleCount: 95,
        status: 'Collecting Samples',
        qualityScore: 89.2,
        formatInfo: 'CSV • 1000 Hz dual-channel sEMG & Throat Mic',
        lastUpdated: DateTime.now().subtract(const Duration(hours: 14)),
      ),
      DatasetModel(
        id: 'DS-003',
        name: 'Daily Comfort & Activities',
        description: 'Living assistance expressions and general conversational responses.',
        wordLabels: ['HUNGRY', 'TIRED', 'COLD', 'WARM', 'REST', 'HAPPY'],
        sampleCount: 60,
        status: 'Vocabulary Defined',
        qualityScore: 91.0,
        formatInfo: 'CSV • 1000 Hz dual-channel sEMG & Throat Mic',
        lastUpdated: DateTime.now().subtract(const Duration(days: 3)),
      ),
    ]);

    // Recordings
    _recordings.addAll([
      RecordingItem(
        id: 'REC-101',
        participantId: 'MV-001',
        participantName: 'Participant Alpha',
        wordLabel: 'HELLO',
        durationSeconds: 2.1,
        timestamp: DateTime.now().subtract(const Duration(minutes: 45)),
        isSimulated: true,
      ),
      RecordingItem(
        id: 'REC-102',
        participantId: 'MV-001',
        participantName: 'Participant Alpha',
        wordLabel: 'I NEED HELP',
        durationSeconds: 2.8,
        timestamp: DateTime.now().subtract(const Duration(minutes: 38)),
        isSimulated: true,
      ),
      RecordingItem(
        id: 'REC-103',
        participantId: 'MV-002',
        participantName: 'Participant Beta',
        wordLabel: 'THANK YOU',
        durationSeconds: 1.9,
        timestamp: DateTime.now().subtract(const Duration(hours: 3)),
        isSimulated: true,
      ),
      RecordingItem(
        id: 'REC-104',
        participantId: 'MV-003',
        participantName: 'Participant Gamma',
        wordLabel: 'WATER',
        durationSeconds: 1.6,
        timestamp: DateTime.now().subtract(const Duration(hours: 5)),
        isSimulated: true,
      ),
    ]);

    // Initial Messages
    _messages.addAll([
      MessageItem(
        id: 'MSG-001',
        text: 'Hello, good morning.',
        timestamp: DateTime.now().subtract(const Duration(minutes: 18)),
        isSpoken: true,
        isFavorite: true,
      ),
      MessageItem(
        id: 'MSG-002',
        text: 'I need water please.',
        timestamp: DateTime.now().subtract(const Duration(minutes: 42)),
        isSpoken: true,
      ),
      MessageItem(
        id: 'MSG-003',
        text: 'Thank you for your assistance.',
        timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        isSpoken: true,
        isFavorite: true,
      ),
    ]);
  }

  @override
  void dispose() {
    _ttsTimer?.cancel();
    _connectionTimer?.cancel();
    _signalTimer?.cancel();
    super.dispose();
  }
}
