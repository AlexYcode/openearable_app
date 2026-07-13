// ignore_for_file: require_trailing_commas

import 'dart:convert';
import 'dart:io';

import 'trial_csv_utils.dart';

class TrialSessionFileLayout {
  final Directory sessionDirectory;
  final Directory rawDirectory;
  final File participantRefJson;
  final File sessionMetadataJson;
  final File derivedTimelineCsv;
  final File adaptationEventsCsv;
  final File metronomeEventsCsv;
  final File summaryCsv;

  const TrialSessionFileLayout({
    required this.sessionDirectory,
    required this.rawDirectory,
    required this.participantRefJson,
    required this.sessionMetadataJson,
    required this.derivedTimelineCsv,
    required this.adaptationEventsCsv,
    required this.metronomeEventsCsv,
    required this.summaryCsv,
  });
}

class TrialFileWriter {
  Future<TrialSessionFileLayout> ensureSessionLayout({
    required Directory baseDirectory,
    required String sessionId,
  }) async {
    final Directory root = Directory(
        '${baseDirectory.path}${Platform.pathSeparator}cadence_control_recordings');
    if (!await root.exists()) {
      await root.create(recursive: true);
    }

    final Directory sessionDirectory =
        Directory('${root.path}${Platform.pathSeparator}$sessionId');
    if (!await sessionDirectory.exists()) {
      await sessionDirectory.create(recursive: true);
    }

    final Directory rawDirectory =
        Directory('${sessionDirectory.path}${Platform.pathSeparator}raw');
    if (!await rawDirectory.exists()) {
      await rawDirectory.create(recursive: true);
    }

    return TrialSessionFileLayout(
      sessionDirectory: sessionDirectory,
      rawDirectory: rawDirectory,
      participantRefJson: File(
          '${sessionDirectory.path}${Platform.pathSeparator}participant_ref.json'),
      sessionMetadataJson: File(
          '${sessionDirectory.path}${Platform.pathSeparator}session_metadata.json'),
      derivedTimelineCsv: File(
          '${sessionDirectory.path}${Platform.pathSeparator}derived_timeline.csv'),
      adaptationEventsCsv: File(
          '${sessionDirectory.path}${Platform.pathSeparator}adaptation_events.csv'),
      metronomeEventsCsv: File(
          '${sessionDirectory.path}${Platform.pathSeparator}metronome_events.csv'),
      summaryCsv:
          File('${sessionDirectory.path}${Platform.pathSeparator}summary.csv'),
    );
  }

  Future<void> writeJsonFile({
    required File file,
    required Map<String, dynamic> json,
  }) async {
    final String content = const JsonEncoder.withIndent('  ').convert(json);
    await file.writeAsString('$content\n', flush: true);
  }

  Future<void> writeCsvWithHeader({
    required File file,
    required List<String> header,
  }) async {
    if (await file.exists()) {
      final int length = await file.length();
      if (length > 0) {
        return;
      }
    }

    final IOSink sink = file.openWrite(mode: FileMode.writeOnlyAppend);
    sink.writeln(TrialCsvUtils.encodeCsvRow(header));
    await sink.flush();
    await sink.close();
  }

  Future<void> appendCsvRow({
    required File file,
    required List<String> row,
  }) async {
    final IOSink sink = file.openWrite(mode: FileMode.writeOnlyAppend);
    sink.writeln(TrialCsvUtils.encodeCsvRow(row));
    await sink.flush();
    await sink.close();
  }

  Future<void> writeRawPlaceholderHeaders({
    required TrialSessionFileLayout layout,
  }) async {
    await _writeRawHeader(
      file: File(
          '${layout.rawDirectory.path}${Platform.pathSeparator}openearable_accelerometer.csv'),
      header: <String>['utc_timestamp', 'device_timestamp', 'x', 'y', 'z'],
    );
    await _writeRawHeader(
      file: File(
          '${layout.rawDirectory.path}${Platform.pathSeparator}openearable_gyroscope.csv'),
      header: <String>['utc_timestamp', 'device_timestamp', 'x', 'y', 'z'],
    );
    await _writeRawHeader(
      file: File(
          '${layout.rawDirectory.path}${Platform.pathSeparator}openearable_ppg.csv'),
      header: <String>[
        'utc_timestamp',
        'device_timestamp',
        'red',
        'ir',
        'green',
        'ambient'
      ],
    );
    await _writeRawHeader(
      file: File(
          '${layout.rawDirectory.path}${Platform.pathSeparator}polar_hr_rr.csv'),
      header: <String>[
        'utc_timestamp',
        'device_timestamp',
        'hr_bpm',
        'rr_interval_ms',
        'rr_intervals_ms',
        'polar_rmssd_ms',
        'polar_sdnn_ms'
      ],
    );
    await _writeRawHeader(
      file: File(
          '${layout.rawDirectory.path}${Platform.pathSeparator}polar_accelerometer.csv'),
      header: <String>['utc_timestamp', 'device_timestamp', 'x', 'y', 'z'],
    );
  }

  Future<void> _writeRawHeader({
    required File file,
    required List<String> header,
  }) async {
    await writeCsvWithHeader(file: file, header: header);
  }
}
