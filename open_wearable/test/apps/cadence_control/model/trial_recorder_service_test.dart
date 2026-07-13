// ignore_for_file: require_trailing_commas

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_adaptation_event.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_derived_timeline_sample.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_reading.dart';
import 'package:open_wearable/apps/cadence_control/model/ppg_filter.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_participant_ref.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_recorder_service.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_recording_state.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_metronome_event.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_metadata.dart';

void main() {
  group('TrialRecorderService', () {
    late Directory tempDir;
    late TrialRecorderService service;

    setUp(() async {
      tempDir =
          await Directory.systemTemp.createTemp('trial_recorder_service_test_');
      service = TrialRecorderService();
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    TrialParticipantRef buildParticipant() {
      return TrialParticipantRef(
        participantId: 'P0007',
        participantIdMode: TrialParticipantIdMode.sequential,
        createdAtUtc: DateTime.utc(2026, 6, 25),
      );
    }

    TrialSessionMetadata buildMetadata() {
      return TrialSessionMetadata(
        participantId: 'P0007',
        sessionId: '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
        condition: 'adaptiveContinuous',
        age: 30,
        genderCategory: 'other',
        enteredHrMax: 190,
        weeklyRunningKm: 24,
      );
    }

    TrialDerivedTimelineSample buildSample(int elapsedMs, double hr) {
      return TrialDerivedTimelineSample(
        utcTimestamp: DateTime.utc(2026, 6, 25, 10, 0, elapsedMs ~/ 1000),
        participantId: 'P0007',
        sessionId: '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
        sessionElapsedMs: elapsedMs,
        selectedHr: hr,
        targetHrLow: 140,
        targetHrHigh: 150,
        openearableHr: hr,
        polarHr: hr - 1,
        openearablePpgQuality: 'good',
      );
    }

    TrialAdaptationEvent buildEvent() {
      return TrialAdaptationEvent(
        utcTimestamp: DateTime.utc(2026, 6, 25, 10, 0, 1),
        participantId: 'P0007',
        sessionId: '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
        previousEffectiveMusicBpm: 160,
        newEffectiveMusicBpm: 163,
        action: 'increase',
        success: true,
      );
    }

    test('cannot add sample before start', () async {
      expect(
        () => service.addDerivedSample(buildSample(0, 145)),
        throwsStateError,
      );
    });

    test('cannot start twice', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      expect(
        () => service.start(
          participantRef: buildParticipant(),
          metadata: buildMetadata(),
          baseDirectory: tempDir,
        ),
        throwsStateError,
      );
    });

    test('cannot restart after completion without reset', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      await service.stopCompleted();

      expect(
        () => service.start(
          participantRef: buildParticipant(),
          metadata: buildMetadata(),
          baseDirectory: tempDir,
        ),
        throwsStateError,
      );
    });

    test('can restart after reset', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      await service.stopCompleted();
      await service.reset();

      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      expect(service.state.phase, TrialRecordingPhase.recording);
      expect(service.state.sampleCount, 0);
    });

    test('writes participant/session json, timeline, adaptation and summary',
        () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      await service.addDerivedSample(buildSample(0, 145));
      await service.addDerivedSample(buildSample(1000, 147));
      await service.addAdaptationEvent(buildEvent());

      final summary = await service.stopCompleted(
        feedback: TrialFeedback(
          timestampUtc: DateTime.utc(2026, 6, 25, 10, 30),
          feelingScale: 2,
        ),
      );

      expect(service.state.phase, TrialRecordingPhase.completed);
      expect(summary.totalTimeInZone, greaterThanOrEqualTo(0));

      final sessionDir = Directory(service.state.sessionDirectoryPath!);
      expect(
          await File(
                  '${sessionDir.path}${Platform.pathSeparator}participant_ref.json')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${sessionDir.path}${Platform.pathSeparator}session_metadata.json')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${sessionDir.path}${Platform.pathSeparator}derived_timeline.csv')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${sessionDir.path}${Platform.pathSeparator}adaptation_events.csv')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${sessionDir.path}${Platform.pathSeparator}metronome_events.csv')
              .exists(),
          isTrue);
      expect(
          await File('${sessionDir.path}${Platform.pathSeparator}summary.csv')
              .exists(),
          isTrue);
      expect(
          await Directory('${sessionDir.path}${Platform.pathSeparator}raw')
              .exists(),
          isTrue);

      final timelineLines = await File(
              '${sessionDir.path}${Platform.pathSeparator}derived_timeline.csv')
          .readAsLines();
      expect(timelineLines.length, greaterThanOrEqualTo(3));

      final adaptationLines = await File(
              '${sessionDir.path}${Platform.pathSeparator}adaptation_events.csv')
          .readAsLines();
      expect(adaptationLines.length, greaterThanOrEqualTo(2));

      final metronomeLines = await File(
              '${sessionDir.path}${Platform.pathSeparator}metronome_events.csv')
          .readAsLines();
      expect(metronomeLines.length, greaterThanOrEqualTo(1));

      final summaryLines =
          await File('${sessionDir.path}${Platform.pathSeparator}summary.csv')
              .readAsLines();
      expect(summaryLines.length, greaterThanOrEqualTo(2));
    });

    test('writes metronome tick and warning events', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      await service.addMetronomeEvent(
        TrialMetronomeEvent(
          utcTimestamp: DateTime.utc(2026, 6, 25, 10, 0),
          participantId: 'P0007',
          sessionId: '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
          eventType: TrialMetronomeEventType.tick,
          tick: 1,
          isAccent: true,
          metronomeBpm: 160,
          timeSignature: 4,
          audioOutputMode: 'asset_audio_with_metronome',
        ),
      );
      await service.addMetronomeEvent(
        TrialMetronomeEvent(
          utcTimestamp: DateTime.utc(2026, 6, 25, 10, 0, 1),
          participantId: 'P0007',
          sessionId: '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
          eventType: TrialMetronomeEventType.warning,
          message: 'Metronome expected but unavailable.',
        ),
      );

      final sessionDir = Directory(service.state.sessionDirectoryPath!);
      final lines = await File(
        '${sessionDir.path}${Platform.pathSeparator}metronome_events.csv',
      ).readAsLines();

      expect(lines.length, 3);
      expect(lines[1], contains('tick'));
      expect(lines[1], contains('true'));
      expect(lines[2], contains('warning'));
    });

    test('empty session still writes summary', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      final summary = await service.stopCompleted();
      expect(summary.totalTimeInZone, 0);
      expect(service.state.phase, TrialRecordingPhase.completed);
    });

    test('early stop writes early_stop true', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      await service.addDerivedSample(buildSample(0, 120));
      final summary = await service.stopEarly(earlyStopReason: 'user_stop');

      expect(summary.earlyStop, isTrue);
      expect(summary.earlyStopReason, 'user_stop');
      expect(service.state.phase, TrialRecordingPhase.earlyStopped);
    });

    test('questionnaire status updates metadata and completed summary',
        () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );
      final status = TrialExternalQuestionnaireStatus(
        provider: ExternalQuestionnaireProvider.sosciSurvey,
        generatedUrl: 'https://survey.example.test/?r=S1',
        openedAtUtc: DateTime.utc(2026, 6, 25, 10, 30),
        markedCompletedAtUtc: DateTime.utc(2026, 6, 25, 10, 35),
        status: ExternalQuestionnaireStatusValue.manuallyMarkedCompleted,
      );

      await service.updateExternalQuestionnaireStatus(status);
      final metadataJson = await File(
        '${service.state.sessionDirectoryPath}${Platform.pathSeparator}session_metadata.json',
      ).readAsString();
      expect(metadataJson, contains('manually_marked_completed'));

      final summary = await service.stopCompleted(
        externalQuestionnaireStatus: status,
      );
      expect(
        summary.externalQuestionnaireStatus,
        'manually_marked_completed',
      );
      expect(summary.feedbackCompleted, isTrue);
    });

    test('writes raw sensor rows', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      await service.addOpenEarablePpgRawSample(
        const PpgOpticalSample(
          timestamp: 123,
          red: 1,
          ir: 2,
          green: 3,
          ambient: 4,
        ),
      );
      await service.addOpenEarableAccelerometerRawSample(
        const PpgMotionSample(
          timestamp: 456,
          x: 5,
          y: 6,
          z: 7,
        ),
      );
      await service.addOpenEarableGyroscopeRawSample(
        const PpgMotionSample(
          timestamp: 654,
          x: 8,
          y: 9,
          z: 10,
        ),
      );
      await service.addPolarHrRawSample(
        HeartRateReading(
          beatsPerMinute: 171,
          sourceTimestamp: 789,
          receivedAt: DateTime.utc(2026, 6, 25, 10, 0),
          isFresh: true,
          isHighQuality: true,
          rrIntervalsMs: const <int>[800, 820],
          rmssdMs: 20,
          sdnnMs: 14,
        ),
      );

      final sessionDir = Directory(service.state.sessionDirectoryPath!);
      final ppgLines = await File(
        '${sessionDir.path}${Platform.pathSeparator}raw${Platform.pathSeparator}openearable_ppg.csv',
      ).readAsLines();
      final accelLines = await File(
        '${sessionDir.path}${Platform.pathSeparator}raw${Platform.pathSeparator}openearable_accelerometer.csv',
      ).readAsLines();
      final gyroLines = await File(
        '${sessionDir.path}${Platform.pathSeparator}raw${Platform.pathSeparator}openearable_gyroscope.csv',
      ).readAsLines();
      final polarLines = await File(
        '${sessionDir.path}${Platform.pathSeparator}raw${Platform.pathSeparator}polar_hr_rr.csv',
      ).readAsLines();

      expect(ppgLines.length, 2);
      expect(accelLines.length, 2);
      expect(gyroLines.length, 2);
      expect(polarLines.length, 2);
      expect(
        polarLines.first,
        'utc_timestamp,device_timestamp,hr_bpm,rr_interval_ms,rr_intervals_ms,polar_rmssd_ms,polar_sdnn_ms',
      );
      expect(polarLines.last, contains('800|820,20.0,14.0'));
    });

    test('session folder name does not include sensitive labels', () async {
      await service.start(
        participantRef: buildParticipant(),
        metadata: buildMetadata(),
        baseDirectory: tempDir,
      );

      final path = service.state.sessionDirectoryPath!.toLowerCase();
      expect(path.contains('age'), isFalse);
      expect(path.contains('gender'), isFalse);
      expect(path.contains('hrmax'), isFalse);
      expect(path.contains('weekly'), isFalse);
    });
  });
}
