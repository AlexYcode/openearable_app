import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_csv_reader.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_session_analysis_service.dart';

void main() {
  group('TrialCsvReader', () {
    test('parses RFC-4180 quoting, CRLF, and embedded newlines', () {
      final rows = TrialCsvReader.parse(
        'a,b,c\r\n1,"two, quoted","line 1\nline 2"\r\n'
        '2,"say ""hi""",done',
      );

      expect(rows, hasLength(3));
      expect(rows[1], ['1', 'two, quoted', 'line 1\nline 2']);
      expect(rows[2], ['2', 'say "hi"', 'done']);
    });
  });

  group('TrialSessionAnalysisService', () {
    late Directory temp;
    late Directory recordings;

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('trial_analysis_');
      recordings = Directory(
        '${temp.path}${Platform.pathSeparator}cadence_control_recordings',
      );
      await recordings.create();
    });

    tearDown(() => temp.delete(recursive: true));

    Future<Directory> writeSession({
      required String sessionId,
      required String participantId,
      required DateTime started,
      String? timeline,
      bool earlyStop = false,
    }) async {
      final directory = Directory(
        '${recordings.path}${Platform.pathSeparator}$sessionId',
      );
      await directory.create();
      await File(
        '${directory.path}${Platform.pathSeparator}session_metadata.json',
      ).writeAsString(
        jsonEncode({
          'participant_id': participantId,
          'session_id': sessionId,
          'start_time': started.toIso8601String(),
          'condition': 'noAudio',
          'used_hr_max': 200,
          'early_stop': earlyStop,
          'created_at_utc': started.toIso8601String(),
        }),
      );
      if (timeline != null) {
        await File(
          '${directory.path}${Platform.pathSeparator}derived_timeline.csv',
        ).writeAsString(timeline);
      }
      return directory;
    }

    test('discovers newest sessions and filters participant', () async {
      await writeSession(
        sessionId: 'old',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 1),
      );
      await writeSession(
        sessionId: 'new',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 2),
      );
      await writeSession(
        sessionId: 'other',
        participantId: 'P2',
        started: DateTime.utc(2026, 1, 3),
      );

      final service = TrialSessionAnalysisService();
      final all = await service.discoverSessions(baseDirectory: temp);
      final current = await service.discoverSessions(
        baseDirectory: temp,
        participantId: 'P1',
      );

      expect(all.map((item) => item.sessionId), ['other', 'new', 'old']);
      expect(current.map((item) => item.sessionId), ['new', 'old']);
    });

    test('computes filtered and raw metrics for both windows', () async {
      const header =
          'session_elapsed_ms,phase,selected_hr,openearable_hr,openearable_hr_age_ms,openearable_hr_controller_eligible,polar_hr,polar_hr_age_ms,polar_connected,selected_cadence_source,cadence_earable,cadence_earable_quality,cadence_polar,cadence_polar_quality,target_hr_low,target_hr_high\n';
      final directory = await writeSession(
        sessionId: 'S1',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 1),
        timeline: '$header'
            '0,warmup,80,82,100,true,81,100,true,openEarable,100,good,,,100,120\n'
            '1000,targetRun,120,119,100,true,121,100,true,openEarable,160,good,,,100,120\n'
            '2000,targetRun,140,220,4000,false,139,4000,true,openEarable,170,poor,,,100,120\n',
      );

      final analysis =
          await TrialSessionAnalysisService().loadSession(directory);
      expect(
        analysis.wholeSessionMetrics.selectedHr.mean,
        closeTo(113.33, .01),
      );
      expect(analysis.targetRunMetrics.selectedHr.minimum, 120);
      expect(analysis.targetRunMetrics.selectedHr.maximum, 140);
      expect(analysis.targetRunMetrics.openearableHr.validCount, 1);
      expect(analysis.targetRunMetrics.openearableHr.excludedCount, 1);
      expect(analysis.targetRunMetrics.openearableHr.maximum, 119);
      expect(analysis.targetRunMetrics.openearableHr.rawMaximum, 220);
      expect(analysis.targetRunMetrics.selectedCadence.validCount, 1);
      expect(analysis.targetRunMetrics.selectedCadence.rawMaximum, 170);
    });

    test('reconstructs whole-session elapsed time when phase timers reset',
        () async {
      const header =
          'session_elapsed_ms,phase,selected_hr,polar_hr,polar_connected\n';
      final directory = await writeSession(
        sessionId: 'S1',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 1),
        timeline: '$header'
            '0,warmup,100,100,true\n'
            '1000,warmup,101,101,true\n'
            '0,targetRun,120,120,true\n'
            '1000,targetRun,121,121,true\n'
            '0,cooldown,110,110,true\n',
      );

      final analysis =
          await TrialSessionAnalysisService().loadSession(directory);

      expect(
        analysis.samples.map((sample) => sample.elapsedSeconds),
        [0, 1, 2, 3, 4],
      );
      expect(analysis.durationSeconds, 5);
      expect(analysis.phaseDurationsSeconds['warmup'], 2);
      expect(analysis.phaseDurationsSeconds['targetRun'], 2);
      expect(analysis.phaseDurationsSeconds['cooldown'], 1);
    });

    test('treats connected polar HR without age as usable data', () async {
      const header = 'session_elapsed_ms,phase,polar_hr,polar_connected\n';
      final directory = await writeSession(
        sessionId: 'S1',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 1),
        timeline: '$header'
            '0,targetRun,120,true\n'
            '1000,targetRun,122,true\n',
      );

      final analysis =
          await TrialSessionAnalysisService().loadSession(directory);

      expect(analysis.targetRunMetrics.polarHr.validCount, 2);
      expect(analysis.targetRunMetrics.polarHr.excludedCount, 0);
      expect(analysis.targetRunMetrics.polarHr.mean, 121);
    });

    test('loads early stop and reports missing target-run data', () async {
      final directory = await writeSession(
        sessionId: 'S1',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 1),
        earlyStop: true,
        timeline: 'session_elapsed_ms,phase\n0,warmup\n',
      );

      final analysis =
          await TrialSessionAnalysisService().loadSession(directory);
      expect(analysis.descriptor.earlyStop, isTrue);
      expect(analysis.warnings, contains('Session ended early.'));
      expect(analysis.targetRunMetrics.selectedHr.hasUsableData, isFalse);
    });

    test('rejects a folder without timeline', () async {
      final directory = await writeSession(
        sessionId: 'S1',
        participantId: 'P1',
        started: DateTime.utc(2026, 1, 1),
      );

      expect(
        () => TrialSessionAnalysisService().loadSession(directory),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
