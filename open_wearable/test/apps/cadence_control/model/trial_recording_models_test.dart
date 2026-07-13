import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_adaptation_event.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_csv_utils.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_derived_timeline_sample.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_config.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_external_questionnaire_status.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_interview_audio_metadata.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_participant_ref.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_id.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_metadata.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_summary.dart';

void main() {
  group('trial recording models', () {
    test('random participant ID format', () {
      final id = TrialParticipantRef.generateRandomShortId(
        prefix: 'P',
        length: 4,
        random: Random(7),
      );

      expect(id, hasLength(5));
      expect(RegExp(r'^P[A-Z0-9]{4}$').hasMatch(id), isTrue);
    });

    test('file-safe session ID and no sensitive metadata in name', () {
      final sessionId = TrialSessionId.create(
        participantId: 'P7K4M',
        sessionSequenceNumber: 3,
        startedAtUtc: DateTime.utc(2026, 5, 29, 14, 22, 33),
        condition: 'adaptiveContinuous',
        randomSessionSuffix: 'A8Q2',
      );

      expect(
        sessionId.sessionId,
        '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
      );
      expect(TrialSessionId.isWindowsFileSafe(sessionId.sessionId), isTrue);

      final sensitiveHints = <String>[
        'age',
        'gender',
        'hrmax',
        'weekly',
        'route',
      ];
      for (final hint in sensitiveHints) {
        expect(sessionId.sessionId.toLowerCase().contains(hint), isFalse);
      }
    });

    test('json roundtrip for models', () {
      final participant = TrialParticipantRef(
        participantId: 'P0007',
        participantIdMode: TrialParticipantIdMode.sequential,
        createdAtUtc: DateTime.utc(2026, 6, 1),
        notes: 'pilot cohort',
      );

      final metadata = TrialSessionMetadata(
        participantId: 'P0007',
        sessionId: 'S1',
        condition: 'adaptiveContinuous',
        age: 30,
        heightCm: 178.5,
        weightKg: 72.3,
        restingHeartRateBpm: 54,
        restingHeartRateSnapshotBpm: 56,
        restingHeartRateSnapshotSource: 'polar',
        restingHeartRateSnapshotAtUtc: DateTime.utc(2026, 6, 1, 11, 55),
        measuredHrMaxSource: 'lab',
        usuallyRunsWithMusic: true,
        weatherCondition: 'sunny',
        ambientTemperatureIfAvailable: 21.5,
        windSpeedKmh: 8,
        surface: 'forest',
        targetHeartRateZone: 'zone4',
        createdAtUtc: DateTime.utc(2026, 6, 1, 12),
      );

      final sample = TrialDerivedTimelineSample(
        utcTimestamp: DateTime.utc(2026, 6, 1, 12, 0, 1),
        participantId: 'P0007',
        sessionId: 'S1',
        selectedHr: 151,
      );

      final event = TrialAdaptationEvent(
        utcTimestamp: DateTime.utc(2026, 6, 1, 12, 0, 2),
        participantId: 'P0007',
        sessionId: 'S1',
        previousEffectiveMusicBpm: 160,
        newEffectiveMusicBpm: 164,
      );

      final feedback = TrialFeedback(
        timestampUtc: DateTime.utc(2026, 6, 1, 12, 30),
        feelingScale: 2,
        feltArousalScale: 4,
        rpeCr10: 6.5,
        musicHelpfulnessLikert: 5,
      );

      final questionnaireConfig = TrialExternalQuestionnaireConfig(
        provider: ExternalQuestionnaireProvider.sosciSurvey,
        baseUrl: 'https://survey.example.test',
        questionnaireId: 'cycle7',
        languageCode: 'de',
        useAccessCode: true,
        accessCode: 'ACCESS-123',
        includeParticipantId: true,
        includeSessionId: true,
        includeCondition: true,
        includeSessionSequence: true,
        customQueryParameters: <String, String>{'u_device': 'openwearable'},
      );

      final questionnaireStatus = TrialExternalQuestionnaireStatus(
        provider: ExternalQuestionnaireProvider.sosciSurvey,
        generatedUrl:
            'https://survey.example.test/cycle7?r=S1&u_participant_id=P0007',
        openedAtUtc: DateTime.utc(2026, 6, 1, 12, 5),
        externalReference: 'ref-123',
        externalInterviewToken: 'token-456',
        status: ExternalQuestionnaireStatusValue.opened,
      );

      final interviewAudio = TrialInterviewAudioMetadata(
        enabled: true,
        consentConfirmed: true,
        recordingStartedAtUtc: DateTime.utc(2026, 6, 1, 12, 31),
        recordingStoppedAtUtc: DateTime.utc(2026, 6, 1, 12, 32),
        durationMs: 60000,
        requestedFormat: 'mp3',
        actualFormat: 'm4a',
        relativePath: 'interview/interview_001.m4a',
        fileName: 'interview_001.m4a',
        mimeType: 'audio/mp4',
        sampleRateHz: 48000,
        bitRate: 128000,
        recorderBackend: 'flutter_sound',
        status: TrialInterviewAudioStatus.saved,
      );

      final summary = TrialSessionSummary(
        participantId: 'P0007',
        sessionId: 'S1',
        totalTimeInZone: 10,
        percentTimeInZone: 50,
        timeBelowZone: 5,
        timeAboveZone: 5,
        numberOfTempoChanges: 2,
        numberOfSourceSwitches: 1,
        earlyStop: false,
      );

      expect(
        TrialParticipantRef.fromJson(participant.toJson()).participantId,
        participant.participantId,
      );
      expect(
        TrialSessionMetadata.fromJson(metadata.toJson()).sessionId,
        metadata.sessionId,
      );
      final roundtripMetadata =
          TrialSessionMetadata.fromJson(metadata.toJson());
      expect(roundtripMetadata.heightCm, 178.5);
      expect(roundtripMetadata.weightKg, 72.3);
      expect(roundtripMetadata.restingHeartRateBpm, 54);
      expect(roundtripMetadata.restingHeartRateSnapshotBpm, 56);
      expect(roundtripMetadata.restingHeartRateSnapshotSource, 'polar');
      expect(roundtripMetadata.measuredHrMaxSource, 'lab');
      expect(roundtripMetadata.usuallyRunsWithMusic, isTrue);
      expect(roundtripMetadata.weatherCondition, 'sunny');
      expect(roundtripMetadata.windSpeedKmh, 8);
      expect(roundtripMetadata.targetHeartRateZone, 'zone4');
      expect(
        TrialDerivedTimelineSample.fromJson(sample.toJson()).participantId,
        sample.participantId,
      );
      expect(
        TrialAdaptationEvent.fromJson(event.toJson()).sessionId,
        event.sessionId,
      );
      expect(
        TrialFeedback.fromJson(feedback.toJson()).rpeCr10,
        feedback.rpeCr10,
      );
      expect(
        TrialExternalQuestionnaireConfig.fromJson(
          questionnaireConfig.toJson(),
        ).accessCode,
        questionnaireConfig.accessCode,
      );
      expect(
        TrialExternalQuestionnaireStatus.fromJson(
          questionnaireStatus.toJson(),
        ).externalReference,
        questionnaireStatus.externalReference,
      );
      expect(
        TrialInterviewAudioMetadata.fromJson(interviewAudio.toJson()).fileName,
        interviewAudio.fileName,
      );
      expect(
        TrialSessionSummary.fromJson(summary.toJson()).totalTimeInZone,
        summary.totalTimeInZone,
      );
    });

    test('csv escaping handles commas quotes and newlines', () {
      final escaped = TrialCsvUtils.encodeCsvRow(
        const <Object?>['a,b', 'x"y', 'line1\nline2'],
      );

      expect(escaped, '"a,b","x""y","line1\nline2"');
    });

    test('derived timeline header exactly matches required columns', () {
      const expected = <String>[
        'utc_timestamp',
        'app_monotonic_timestamp_us',
        'session_elapsed_ms',
        'participant_id',
        'session_id',
        'phase',
        'condition',
        'strategy',
        'target_hr_low',
        'target_hr_high',
        'target_hr_center',
        'openearable_hr',
        'openearable_hr_age_ms',
        'openearable_ppg_quality',
        'openearable_hr_controller_eligible',
        'polar_hr',
        'polar_hr_age_ms',
        'polar_connected',
        'polar_rmssd_ms',
        'polar_sdnn_ms',
        'selected_hr_source',
        'selected_hr',
        'openearable_minus_polar_hr',
        'cadence_earable',
        'cadence_earable_quality',
        'cadence_polar',
        'cadence_polar_quality',
        'selected_cadence_source',
        'natural_cadence_warmup',
        'music_mode',
        'music_base_bpm',
        'playback_speed',
        'effective_music_bpm',
        'track_id',
        'audio_route',
        'adaptation_action',
        'adaptation_reason',
        'hr_error',
        'hr_trend_bpm_per_min',
        'user_override',
        'sensor_connection_state',
        'early_stop',
      ];
      expect(TrialDerivedTimelineSample.csvHeader, expected);
    });

    test('adaptation events header exactly matches required columns', () {
      const expected = <String>[
        'utc_timestamp',
        'app_monotonic_timestamp_us',
        'session_elapsed_ms',
        'participant_id',
        'session_id',
        'phase',
        'condition',
        'strategy',
        'previous_effective_music_bpm',
        'requested_effective_music_bpm',
        'clamped_effective_music_bpm',
        'new_effective_music_bpm',
        'previous_track_id',
        'new_track_id',
        'action',
        'reason',
        'selected_hr',
        'target_hr_low',
        'target_hr_high',
        'target_hr_center',
        'cadence',
        'cadence_quality',
        'success',
        'notes',
      ];
      expect(TrialAdaptationEvent.csvHeader, expected);
    });

    test('summary header exactly matches required columns', () {
      const expected = <String>[
        'participant_id',
        'session_id',
        'time_to_first_target_zone',
        'total_time_in_zone',
        'percent_time_in_zone',
        'time_below_zone',
        'time_above_zone',
        'mean_selected_hr',
        'mean_openearable_hr',
        'mean_polar_hr',
        'openearable_hr_mae_vs_polar',
        'openearable_hr_mae_vs_polar_good_quality_only',
        'mean_cadence',
        'mean_music_bpm',
        'cadence_to_music_error_mean_abs',
        'number_of_tempo_changes',
        'number_of_source_switches',
        'early_stop',
        'early_stop_reason',
        'feeling_scale',
        'felt_arousal_scale',
        'rpe_cr10',
        'music_helpfulness_likert',
        'discomfort_likert',
        'tempo_change_noticeability_likert',
        'beat_synchronization_likert',
        'perceived_control_likert',
        'motivation_likert',
        'enjoyment_likert',
        'feedback_text',
        'feedback_source',
        'feedback_completed',
        'external_questionnaire_status',
        'interview_audio_recorded',
        'interview_audio_relative_path',
        'interview_audio_duration_ms',
        'interview_audio_format',
        'min_selected_hr',
        'max_selected_hr',
        'min_selected_cadence',
        'max_selected_cadence',
        'mean_polar_rmssd_ms',
        'mean_polar_sdnn_ms',
        'resting_heart_rate_snapshot_bpm',
      ];
      expect(TrialSessionSummary.csvHeader, expected);
    });

    test('feedback validation accepts valid ranges', () {
      final feedback = TrialFeedback(
        timestampUtc: DateTime.utc(2026, 1, 1),
        feelingScale: -5,
        feltArousalScale: 6,
        rpeCr10: 10,
        musicHelpfulnessLikert: 5,
        discomfortLikert: 1,
        tempoChangeNoticeabilityLikert: 3,
        beatSynchronizationLikert: 4,
        perceivedControlLikert: 2,
        motivationLikert: 5,
        enjoymentLikert: 4,
      );

      expect(feedback.rpeCr10, 10);
    });

    test('feedback validation rejects invalid ranges', () {
      expect(
        () => TrialFeedback(
          timestampUtc: DateTime.utc(2026, 1, 1),
          feelingScale: 6,
        ),
        throwsArgumentError,
      );

      expect(
        () => TrialFeedback(
          timestampUtc: DateTime.utc(2026, 1, 1),
          musicHelpfulnessLikert: 0,
        ),
        throwsArgumentError,
      );
    });

    test('summary handles empty samples', () {
      final metadata =
          TrialSessionMetadata(participantId: 'P0007', sessionId: 'S1');

      final summary = TrialSessionSummary.fromSamples(
        metadata: metadata,
        samples: const <TrialDerivedTimelineSample>[],
        adaptationEvents: const <TrialAdaptationEvent>[],
      );

      expect(summary.totalTimeInZone, 0);
      expect(summary.timeBelowZone, 0);
      expect(summary.timeAboveZone, 0);
      expect(summary.meanSelectedHr, isNull);
    });

    test('summary computes time in/below/above zone and HR MAE', () {
      final metadata =
          TrialSessionMetadata(participantId: 'P0007', sessionId: 'S1');

      final samples = <TrialDerivedTimelineSample>[
        TrialDerivedTimelineSample(
          utcTimestamp: DateTime.utc(2026, 1, 1, 10, 0, 0),
          participantId: 'P0007',
          sessionId: 'S1',
          sessionElapsedMs: 0,
          targetHrLow: 140,
          targetHrHigh: 150,
          selectedHr: 135,
          openearableHr: 136,
          polarHr: 134,
          openearablePpgQuality: 'good',
          selectedHrSource: 'openEarable',
          selectedCadenceSource: 'openEarable',
          cadenceEarable: 160,
          effectiveMusicBpm: 162,
        ),
        TrialDerivedTimelineSample(
          utcTimestamp: DateTime.utc(2026, 1, 1, 10, 0, 1),
          participantId: 'P0007',
          sessionId: 'S1',
          sessionElapsedMs: 1000,
          targetHrLow: 140,
          targetHrHigh: 150,
          selectedHr: 145,
          openearableHr: 146,
          polarHr: 144,
          openearablePpgQuality: 'usable',
          selectedHrSource: 'polar',
          selectedCadenceSource: 'polar',
          cadencePolar: 162,
          effectiveMusicBpm: 160,
        ),
        TrialDerivedTimelineSample(
          utcTimestamp: DateTime.utc(2026, 1, 1, 10, 0, 2),
          participantId: 'P0007',
          sessionId: 'S1',
          sessionElapsedMs: 2000,
          targetHrLow: 140,
          targetHrHigh: 150,
          selectedHr: 151,
          openearableHr: 155,
          polarHr: 150,
          openearablePpgQuality: 'bad',
          selectedHrSource: 'polar',
          selectedCadenceSource: 'openEarable',
          cadenceEarable: 164,
          effectiveMusicBpm: 161,
        ),
      ];

      final events = <TrialAdaptationEvent>[
        TrialAdaptationEvent(
          utcTimestamp: DateTime.utc(2026, 1, 1, 10, 0, 1),
          participantId: 'P0007',
          sessionId: 'S1',
          previousEffectiveMusicBpm: 160,
          newEffectiveMusicBpm: 163,
        ),
        TrialAdaptationEvent(
          utcTimestamp: DateTime.utc(2026, 1, 1, 10, 0, 2),
          participantId: 'P0007',
          sessionId: 'S1',
          previousEffectiveMusicBpm: 163,
          newEffectiveMusicBpm: 163,
        ),
      ];

      final summary = TrialSessionSummary.fromSamples(
        metadata: metadata,
        samples: samples,
        adaptationEvents: events,
      );

      expect(summary.totalTimeInZone, 1);
      expect(summary.timeBelowZone, 1);
      expect(summary.timeAboveZone, 1);
      expect(summary.timeToFirstTargetZone, 1);
      expect(summary.numberOfTempoChanges, 1);
      expect(summary.numberOfSourceSwitches, 1);
      expect(summary.openearableHrMaeVsPolar, closeTo(3.0, 1e-9));
      expect(
        summary.openearableHrMaeVsPolarGoodQualityOnly,
        closeTo(2.0, 1e-9),
      );
    });
  });
}
