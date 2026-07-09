import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'trial_csv_reader.dart';
import 'trial_session_analysis.dart';
import 'trial_session_metadata.dart';

class TrialSessionAnalysisService {
  static const int staleThresholdMs = 3000;

  Future<List<TrialSessionDescriptor>> discoverSessions({
    required Directory baseDirectory,
    String? participantId,
  }) async {
    final root = baseDirectory.path.endsWith('cadence_control_recordings')
        ? baseDirectory
        : Directory(
            '${baseDirectory.path}${Platform.pathSeparator}cadence_control_recordings',
          );
    if (!await root.exists()) return const [];

    final descriptors = <TrialSessionDescriptor>[];
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) continue;
      try {
        final descriptor = await readDescriptor(entity);
        if (participantId == null ||
            descriptor.participantId == participantId) {
          descriptors.add(descriptor);
        }
      } on Object {
        // Ignore unrelated or incomplete folders during discovery.
      }
    }
    descriptors.sort((a, b) => b.startedAtUtc.compareTo(a.startedAtUtc));
    return descriptors;
  }

  Future<TrialSessionDescriptor> readDescriptor(
    Directory sessionDirectory,
  ) async {
    final metadata = await _readMetadata(sessionDirectory);
    return TrialSessionDescriptor(
      directoryPath: sessionDirectory.path,
      participantId: metadata.participantId,
      sessionId: metadata.sessionId,
      condition: metadata.condition,
      startedAtUtc:
          metadata.startTime ?? metadata.date ?? metadata.createdAtUtc,
      earlyStop: metadata.earlyStop ?? false,
    );
  }

  Future<TrialSessionAnalysis> loadSession(Directory sessionDirectory) async {
    final metadata = await _readMetadata(sessionDirectory);
    final timeline = File(
      '${sessionDirectory.path}${Platform.pathSeparator}derived_timeline.csv',
    );
    if (!await timeline.exists()) {
      throw const FormatException('derived_timeline.csv is missing.');
    }
    final records = TrialCsvReader.parseRecords(await timeline.readAsString());
    final samples = <TrialAnalysisSample>[];
    var elapsedOffsetSeconds = 0.0;
    var lastRawElapsedSeconds = 0.0;
    var lastElapsedSeconds = 0.0;
    String? previousPhase;
    for (var index = 0; index < records.length; index++) {
      final row = records[index];
      final phase = _text(row['phase']);
      final rawElapsedSeconds =
          (_double(row['session_elapsed_ms']) ?? index * 1000) / 1000;
      if (index > 0) {
        final phaseChanged =
            phase != null && previousPhase != null && phase != previousPhase;
        final elapsedReset = rawElapsedSeconds < lastRawElapsedSeconds - .5;
        final phaseElapsedRestarted = phaseChanged && rawElapsedSeconds <= 1.5;
        if (elapsedReset || phaseElapsedRestarted) {
          elapsedOffsetSeconds = lastElapsedSeconds + 1;
        }
      }
      final elapsedSeconds = elapsedOffsetSeconds + rawElapsedSeconds;
      samples.add(
        TrialAnalysisSample(
          elapsedSeconds: elapsedSeconds,
          phase: phase,
          targetHrLow: _double(row['target_hr_low']),
          targetHrHigh: _double(row['target_hr_high']),
          selectedHr: _double(row['selected_hr']),
          openearableHr: _double(row['openearable_hr']),
          openearableHrAgeMs: _int(row['openearable_hr_age_ms']),
          openearableHrControllerEligible:
              _bool(row['openearable_hr_controller_eligible']),
          polarHr: _double(row['polar_hr']),
          polarHrAgeMs: _int(row['polar_hr_age_ms']),
          polarConnected: _bool(row['polar_connected']),
          selectedCadenceSource: _text(row['selected_cadence_source']),
          cadenceEarable: _double(row['cadence_earable']),
          cadenceEarableQuality: _text(row['cadence_earable_quality']),
          cadencePolar: _double(row['cadence_polar']),
          cadencePolarQuality: _text(row['cadence_polar_quality']),
        ),
      );
      previousPhase = phase ?? previousPhase;
      lastRawElapsedSeconds = rawElapsedSeconds;
      lastElapsedSeconds = elapsedSeconds;
    }
    final descriptor = TrialSessionDescriptor(
      directoryPath: sessionDirectory.path,
      participantId: metadata.participantId,
      sessionId: metadata.sessionId,
      condition: metadata.condition,
      startedAtUtc:
          metadata.startTime ?? metadata.date ?? metadata.createdAtUtc,
      earlyStop: metadata.earlyStop ?? false,
    );
    final warnings = <String>[
      if (samples.isEmpty) 'No timeline samples were recorded.',
      if (metadata.earlyStop ?? false) 'Session ended early.',
      if (!samples.any((sample) => _isTargetRun(sample.phase)))
        'No target-run samples are available.',
    ];
    return TrialSessionAnalysis(
      descriptor: descriptor,
      metadata: metadata,
      samples: samples,
      targetRunMetrics: _metrics(
        samples.where((sample) => _isTargetRun(sample.phase)).toList(),
      ),
      wholeSessionMetrics: _metrics(samples),
      phaseDurationsSeconds: _phaseDurations(samples),
      warnings: warnings,
    );
  }

  Future<TrialSessionMetadata> _readMetadata(Directory directory) async {
    final file = File(
      '${directory.path}${Platform.pathSeparator}session_metadata.json',
    );
    if (!await file.exists()) {
      throw const FormatException('session_metadata.json is missing.');
    }
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map) {
      throw const FormatException('Invalid session metadata.');
    }
    return TrialSessionMetadata.fromJson(
      decoded.map((key, value) => MapEntry(key.toString(), value)),
    );
  }

  static TrialSessionMetrics _metrics(List<TrialAnalysisSample> samples) {
    return TrialSessionMetrics(
      selectedHr: _stats(samples, (s) => s.selectedHr, (_) => true),
      openearableHr: _stats(
        samples,
        (s) => s.openearableHr,
        (s) =>
            s.openearableHrControllerEligible == true &&
            _freshEnough(s.openearableHrAgeMs),
      ),
      polarHr: _stats(
        samples,
        (s) => s.polarHr,
        (s) => s.polarConnected == true && _freshEnough(s.polarHrAgeMs),
      ),
      selectedCadence: _stats(
        samples,
        (s) => s.selectedCadence,
        (s) => _usableQuality(s.selectedCadenceQuality),
      ),
      openearableCadence: _stats(
        samples,
        (s) => s.cadenceEarable,
        (s) => _usableQuality(s.cadenceEarableQuality),
      ),
      polarCadence: _stats(
        samples,
        (s) => s.cadencePolar,
        (s) => _usableQuality(s.cadencePolarQuality),
      ),
    );
  }

  static TrialMetricStatistics _stats(
    List<TrialAnalysisSample> samples,
    double? Function(TrialAnalysisSample) valueOf,
    bool Function(TrialAnalysisSample) eligible,
  ) {
    final raw = <double>[];
    final valid = <double>[];
    var excluded = 0;
    for (final sample in samples) {
      final value = valueOf(sample);
      if (value == null || !value.isFinite) continue;
      raw.add(value);
      if (eligible(sample)) {
        valid.add(value);
      } else {
        excluded++;
      }
    }
    return TrialMetricStatistics(
      minimum: valid.isEmpty ? null : valid.reduce(min),
      maximum: valid.isEmpty ? null : valid.reduce(max),
      mean: valid.isEmpty ? null : valid.reduce((a, b) => a + b) / valid.length,
      validCount: valid.length,
      excludedCount: excluded,
      rawMinimum: raw.isEmpty ? null : raw.reduce(min),
      rawMaximum: raw.isEmpty ? null : raw.reduce(max),
    );
  }

  static Map<String, double> _phaseDurations(
    List<TrialAnalysisSample> samples,
  ) {
    final bounds = <String, List<double>>{};
    for (final sample in samples) {
      final phase = sample.phase;
      if (phase == null || phase.isEmpty) continue;
      final range = bounds.putIfAbsent(
        phase,
        () => <double>[sample.elapsedSeconds, sample.elapsedSeconds],
      );
      range[0] = min(range[0], sample.elapsedSeconds);
      range[1] = max(range[1], sample.elapsedSeconds);
    }
    return bounds
        .map((phase, range) => MapEntry(phase, range[1] - range[0] + 1));
  }

  static bool _isTargetRun(String? phase) =>
      phase?.replaceAll(RegExp('[^A-Za-z]'), '').toLowerCase() == 'targetrun';
  static bool _freshEnough(int? ageMs) =>
      ageMs == null || ageMs <= staleThresholdMs;
  static bool _usableQuality(String? quality) {
    final normalized = quality?.trim().toLowerCase();
    return normalized == 'good' || normalized == 'fair';
  }

  static String? _text(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
  static double? _double(String? value) => double.tryParse(value?.trim() ?? '');
  static int? _int(String? value) => int.tryParse(value?.trim() ?? '');
  static bool? _bool(String? value) => switch (value?.trim().toLowerCase()) {
        'true' => true,
        'false' => false,
        _ => null,
      };
}
