import 'package:flutter_test/flutter_test.dart';
import 'package:myovoice/main.dart';
import 'package:myovoice/models/recording.dart';
import 'package:myovoice/services/app_state.dart';
import 'package:myovoice/theme/accessibility_controller.dart';

void main() {
  setUp(() {
    AccessibilityController.instance.setReducedMotion(true);
    AppState.instance.stopSignalGenerator();
  });

  tearDown(() {
    AppState.instance.stopSignalGenerator();
    AppState.instance.stopSpeaking();
  });

  group('MyoVoice Application Smoke & Navigation Tests', () {
    testWidgets('Welcome screen renders all branding, tagline, and workspaces',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MyoVoiceApp());
      await tester.pump(const Duration(milliseconds: 200));

      // Brand Title and Tagline
      expect(find.text('MyoVoice'), findsWidgets);
      expect(find.text('YOUR VOICE, YOUR WORDS'), findsOneWidget);
      expect(find.text('AI-powered assistive communication'), findsOneWidget);

      // Role Cards
      expect(find.text('User Communication'), findsOneWidget);
      expect(find.text('Developer Admin'), findsOneWidget);
    });

    testWidgets('Tapping User Communication navigates to User Shell with tabs',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MyoVoiceApp());
      await tester.pump(const Duration(milliseconds: 200));

      // Tap User Communication card
      await tester.tap(find.text('User Communication'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 100));

      // Verify User Shell navigation destinations
      expect(find.text('Home'), findsWidgets);
      expect(find.text('Speak'), findsWidgets);
      expect(find.text('Sensors'), findsWidgets);
      expect(find.text('History'), findsWidgets);
      expect(find.text('A11y'), findsWidgets);
      expect(find.text('Device'), findsWidgets);

      // Verify User Home Dashboard elements
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Open Communication Screen'), findsOneWidget);
    });

    testWidgets('Tapping Developer Admin navigates to Admin Login screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(const MyoVoiceApp());
      await tester.pump(const Duration(milliseconds: 200));

      // Tap Developer Admin card
      await tester.tap(find.text('Developer Admin'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 100));

      // Verify Admin Login Screen elements
      expect(find.text('Admin Portal'), findsOneWidget);
      expect(find.text('PROTOTYPE LOGIN'), findsOneWidget);
      expect(find.text('Sign In to Admin Workspace'), findsOneWidget);

      // Tap Sign In to enter Admin Shell
      await tester.tap(find.text('Sign In to Admin Workspace'));
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 350));

      // Verify Admin Overview Dashboard
      expect(find.text('Overview Dashboard'), findsOneWidget);
      expect(find.text('Total Participants'), findsOneWidget);
      expect(find.text('Total Recordings'), findsOneWidget);
      expect(find.text('AI Model Status'), findsOneWidget);
      expect(find.text('Development Pipeline Status'), findsOneWidget);
    });
  });

  group('AppState Unit Tests', () {
    test('Participant management operations', () {
      final state = AppState.instance;
      final initialCount = state.participants.length;

      // Add
      state.addParticipant('Test Volunteer', age: 30, notes: 'Submental fit test');
      expect(state.participants.length, initialCount + 1);
      final added = state.participants.last;
      expect(added.name, 'Test Volunteer');
      expect(added.age, 30);

      // Update
      state.updateParticipant(added.id, name: 'Updated Volunteer', age: 31, notes: 'Updated notes');
      final updated = state.participants.firstWhere((p) => p.id == added.id);
      expect(updated.name, 'Updated Volunteer');
      expect(updated.age, 31);

      // Delete
      state.deleteParticipant(added.id);
      expect(state.participants.length, initialCount);
    });

    test('Dataset vocabulary management', () {
      final state = AppState.instance;
      expect(state.datasets.isNotEmpty, true);
      final datasetId = state.datasets.first.id;
      final initialCount = state.datasets.first.wordLabels.length;

      // Add Word Label
      state.addWordLabelToDataset(datasetId, 'EMERGENCY_TEST');
      final updated = state.datasets.firstWhere((d) => d.id == datasetId);
      expect(updated.wordLabels.contains('EMERGENCY_TEST'), true);
      expect(updated.wordLabels.length, initialCount + 1);

      // Remove Word Label
      state.removeWordLabelFromDataset(datasetId, 'EMERGENCY_TEST');
      final cleaned = state.datasets.firstWhere((d) => d.id == datasetId);
      expect(cleaned.wordLabels.contains('EMERGENCY_TEST'), false);
    });

    test('Recording storage and retrieval', () {
      final state = AppState.instance;
      final initialRecordings = state.recordings.length;

      final testRec = RecordingItem(
        id: 'REC-TEST-99',
        participantId: 'MV-001',
        participantName: 'Participant Alpha',
        wordLabel: 'TEST_WORD',
        durationSeconds: 1.5,
        timestamp: DateTime.now(),
        isSimulated: true,
      );

      state.addRecording(testRec);
      expect(state.recordings.length, initialRecordings + 1);
      expect(state.recordings.first.id, 'REC-TEST-99');

      state.deleteRecording('REC-TEST-99');
      expect(state.recordings.length, initialRecordings);
    });

    test('Communication history & speech state', () async {
      final state = AppState.instance;

      await state.speakText('Test synthesis sentence');
      expect(state.isSpeaking, true);
      expect(state.currentlySpeakingText, 'Test synthesis sentence');
      expect(state.messages.first.text, 'Test synthesis sentence');

      state.stopSpeaking();
      expect(state.isSpeaking, false);
      expect(state.currentlySpeakingText, null);
    });

    test('Device connection state machine', () {
      final state = AppState.instance;
      expect(state.connectionStatus, DeviceConnectionStatus.disconnected);

      state.startDeviceScanAndConnect();
      expect(state.connectionStatus, DeviceConnectionStatus.scanning);

      state.disconnectDevice();
      expect(state.connectionStatus, DeviceConnectionStatus.disconnected);
    });
  });

  group('AccessibilityController Unit Tests', () {
    test('Settings mutations and resets', () {
      final a11y = AccessibilityController.instance;

      a11y.setTextScale(1.5);
      expect(a11y.textScale, 1.5);

      a11y.setHighContrast(true);
      expect(a11y.highContrast, true);

      a11y.setReducedMotion(true);
      expect(a11y.reducedMotion, true);

      a11y.setSpeechRate(1.4);
      expect(a11y.speechRate, 1.4);

      a11y.setPreferredLanguage('Spanish (ES)');
      expect(a11y.preferredLanguage, 'Spanish (ES)');

      a11y.resetToDefaults();
      expect(a11y.textScale, 1.0);
      expect(a11y.highContrast, false);
      expect(a11y.reducedMotion, false);
      expect(a11y.speechRate, 1.0);
      expect(a11y.preferredLanguage, 'English (US)');
    });
  });
}
