// ignore_for_file: require_trailing_commas

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_file_writer.dart';

void main() {
  group('TrialFileWriter', () {
    late Directory tempDir;
    late TrialFileWriter writer;

    setUp(() async {
      tempDir =
          await Directory.systemTemp.createTemp('trial_file_writer_test_');
      writer = TrialFileWriter();
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('session layout and raw placeholder files are created', () async {
      final layout = await writer.ensureSessionLayout(
        baseDirectory: tempDir,
        sessionId: '20260529T142233Z_P7K4M_S03_adaptiveContinuous_A8Q2',
      );

      await writer.writeRawPlaceholderHeaders(layout: layout);

      expect(await layout.sessionDirectory.exists(), isTrue);
      expect(await layout.rawDirectory.exists(), isTrue);
      expect(
          await File(
                  '${layout.rawDirectory.path}${Platform.pathSeparator}openearable_accelerometer.csv')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${layout.rawDirectory.path}${Platform.pathSeparator}openearable_gyroscope.csv')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${layout.rawDirectory.path}${Platform.pathSeparator}openearable_ppg.csv')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${layout.rawDirectory.path}${Platform.pathSeparator}polar_hr_rr.csv')
              .exists(),
          isTrue);
      expect(
          await File(
                  '${layout.rawDirectory.path}${Platform.pathSeparator}polar_accelerometer.csv')
              .exists(),
          isTrue);
    });

    test('json writing works', () async {
      final layout = await writer.ensureSessionLayout(
        baseDirectory: tempDir,
        sessionId: 'S1',
      );

      await writer.writeJsonFile(
        file: layout.participantRefJson,
        json: <String, dynamic>{'participant_id': 'P0007'},
      );

      final raw = await layout.participantRefJson.readAsString();
      final json = jsonDecode(raw) as Map<String, dynamic>;
      expect(json['participant_id'], 'P0007');
    });

    test('csv headers and row append', () async {
      final layout = await writer.ensureSessionLayout(
        baseDirectory: tempDir,
        sessionId: 'S2',
      );

      await writer.writeCsvWithHeader(
        file: layout.derivedTimelineCsv,
        header: const <String>['a', 'b'],
      );
      await writer.appendCsvRow(
        file: layout.derivedTimelineCsv,
        row: const <String>['1', '2'],
      );

      final lines = await layout.derivedTimelineCsv.readAsLines();
      expect(lines, hasLength(2));
      expect(lines[0], 'a,b');
      expect(lines[1], '1,2');

      // Header should not be duplicated.
      await writer.writeCsvWithHeader(
        file: layout.derivedTimelineCsv,
        header: const <String>['a', 'b'],
      );
      final secondRead = await layout.derivedTimelineCsv.readAsLines();
      expect(secondRead.where((line) => line == 'a,b').length, 1);
    });
  });
}
