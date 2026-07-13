import 'dart:io';

import 'trial_adaptation_event.dart';
import 'trial_derived_timeline_sample.dart';
import 'trial_feedback.dart';
import 'trial_external_questionnaire_status.dart';
import 'trial_file_writer.dart';
import 'trial_participant_ref.dart';
import 'trial_interview_audio_metadata.dart';
import 'trial_metronome_event.dart';
import 'trial_recording_state.dart';
import 'trial_session_metadata.dart';
import 'trial_session_summary.dart';
import 'ppg_filter.dart';
import 'heart_rate_reading.dart';

class TrialRecorderService {
  final TrialFileWriter _fileWriter;

  TrialRecordingState _state = const TrialRecordingState.idle();
  TrialSessionMetadata? _metadata;
  TrialSessionFileLayout? _layout;
  bool _hasStartedSession = false;
  final List<TrialDerivedTimelineSample> _samples =
      <TrialDerivedTimelineSample>[];
  final List<TrialAdaptationEvent> _adaptationEvents = <TrialAdaptationEvent>[];
  final List<TrialMetronomeEvent> _metronomeEvents = <TrialMetronomeEvent>[];

  TrialRecorderService({TrialFileWriter? fileWriter})
      : _fileWriter = fileWriter ?? TrialFileWriter();

  TrialRecordingState get state => _state;
  TrialSessionMetadata? get metadata => _metadata;
  List<TrialDerivedTimelineSample> get samples =>
      List<TrialDerivedTimelineSample>.unmodifiable(_samples);
  List<TrialAdaptationEvent> get adaptationEvents =>
      List<TrialAdaptationEvent>.unmodifiable(_adaptationEvents);
  List<TrialMetronomeEvent> get metronomeEvents =>
      List<TrialMetronomeEvent>.unmodifiable(_metronomeEvents);

  Future<void> start({
    required TrialParticipantRef participantRef,
    required TrialSessionMetadata metadata,
    required Directory baseDirectory,
  }) async {
    if (_hasStartedSession) {
      throw StateError('Trial recording is already active.');
    }

    try {
      final TrialSessionFileLayout layout =
          await _fileWriter.ensureSessionLayout(
        baseDirectory: baseDirectory,
        sessionId: metadata.sessionId,
      );

      await _fileWriter.writeJsonFile(
        file: layout.participantRefJson,
        json: participantRef.toJson(),
      );
      await _fileWriter.writeJsonFile(
        file: layout.sessionMetadataJson,
        json: metadata.toJson(),
      );

      await _fileWriter.writeCsvWithHeader(
        file: layout.derivedTimelineCsv,
        header: TrialDerivedTimelineSample.csvHeader,
      );
      await _fileWriter.writeCsvWithHeader(
        file: layout.adaptationEventsCsv,
        header: TrialAdaptationEvent.csvHeader,
      );
      await _fileWriter.writeCsvWithHeader(
        file: layout.metronomeEventsCsv,
        header: TrialMetronomeEvent.csvHeader,
      );
      await _fileWriter.writeRawPlaceholderHeaders(layout: layout);

      _metadata = metadata;
      _layout = layout;
      _samples.clear();
      _adaptationEvents.clear();
      _metronomeEvents.clear();
      _hasStartedSession = true;
      _state = TrialRecordingState(
        phase: TrialRecordingPhase.recording,
        sessionDirectoryPath: layout.sessionDirectory.path,
        lastError: null,
        sampleCount: 0,
        adaptationEventCount: 0,
        startedAtUtc: DateTime.now().toUtc(),
        endedAtUtc: null,
      );
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> addDerivedSample(TrialDerivedTimelineSample sample) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();

    try {
      _samples.add(sample);
      await _fileWriter.appendCsvRow(
        file: layout.derivedTimelineCsv,
        row: sample.toCsvRow(),
      );
      _state = _state.copyWith(
        sampleCount: _samples.length,
        lastError: null,
      );
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> addAdaptationEvent(TrialAdaptationEvent event) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();

    try {
      _adaptationEvents.add(event);
      await _fileWriter.appendCsvRow(
        file: layout.adaptationEventsCsv,
        row: event.toCsvRow(),
      );
      _state = _state.copyWith(
        adaptationEventCount: _adaptationEvents.length,
        lastError: null,
      );
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> addMetronomeEvent(TrialMetronomeEvent event) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();

    try {
      _metronomeEvents.add(event);
      await _fileWriter.appendCsvRow(
        file: layout.metronomeEventsCsv,
        row: event.toCsvRow(),
      );
      _state = _state.copyWith(lastError: null);
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateExternalQuestionnaireStatus(
    TrialExternalQuestionnaireStatus status,
  ) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();
    final TrialSessionMetadata updatedMetadata = _requireMetadata().copyWith(
      externalQuestionnaireStatus: status,
    );

    try {
      await _fileWriter.writeJsonFile(
        file: layout.sessionMetadataJson,
        json: updatedMetadata.toJson(),
      );
      _metadata = updatedMetadata;
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> updateInterviewAudioMetadata(
    TrialInterviewAudioMetadata metadata,
  ) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();
    final TrialSessionMetadata updatedMetadata = _requireMetadata().copyWith(
      interviewAudioMetadata: metadata,
    );

    try {
      await _fileWriter.writeJsonFile(
        file: layout.sessionMetadataJson,
        json: updatedMetadata.toJson(),
      );
      _metadata = updatedMetadata;
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  Future<void> addOpenEarableAccelerometerRawSample(
    PpgMotionSample sample,
  ) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();
    await _appendRawSample(
      fileName: 'openearable_accelerometer.csv',
      layout: layout,
      row: <Object?>[
        DateTime.now().toUtc().toIso8601String(),
        sample.timestamp,
        sample.x,
        sample.y,
        sample.z,
      ],
    );
  }

  Future<void> addOpenEarableGyroscopeRawSample(PpgMotionSample sample) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();
    await _appendRawSample(
      fileName: 'openearable_gyroscope.csv',
      layout: layout,
      row: <Object?>[
        DateTime.now().toUtc().toIso8601String(),
        sample.timestamp,
        sample.x,
        sample.y,
        sample.z,
      ],
    );
  }

  Future<void> addOpenEarablePpgRawSample(PpgOpticalSample sample) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();
    await _appendRawSample(
      fileName: 'openearable_ppg.csv',
      layout: layout,
      row: <Object?>[
        DateTime.now().toUtc().toIso8601String(),
        sample.timestamp,
        sample.red,
        sample.ir,
        sample.green,
        sample.ambient,
      ],
    );
  }

  Future<void> addPolarHrRawSample(HeartRateReading sample) async {
    _ensureRecording();
    final TrialSessionFileLayout layout = _requireLayout();
    await _appendRawSample(
      fileName: 'polar_hr_rr.csv',
      layout: layout,
      row: <Object?>[
        DateTime.now().toUtc().toIso8601String(),
        sample.sourceTimestamp,
        sample.beatsPerMinute,
        null,
        sample.rrIntervalsMs?.join('|'),
        sample.rmssdMs,
        sample.sdnnMs,
      ],
    );
  }

  Future<TrialSessionSummary> stopCompleted({
    TrialFeedback? feedback,
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
  }) async {
    _ensureRecording();
    return _stopInternal(
      phase: TrialRecordingPhase.completed,
      earlyStop: false,
      earlyStopReason: null,
      feedback: feedback,
      externalQuestionnaireStatus: externalQuestionnaireStatus,
    );
  }

  Future<TrialSessionSummary> stopEarly({
    String? earlyStopReason,
    TrialFeedback? feedback,
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
  }) async {
    _ensureRecording();
    return _stopInternal(
      phase: TrialRecordingPhase.earlyStopped,
      earlyStop: true,
      earlyStopReason: earlyStopReason,
      feedback: feedback,
      externalQuestionnaireStatus: externalQuestionnaireStatus,
    );
  }

  Future<void> abandon({String? reason}) async {
    if (_state.phase != TrialRecordingPhase.recording) {
      return;
    }

    _state = _state.copyWith(
      phase: TrialRecordingPhase.abandoned,
      lastError: reason,
      endedAtUtc: DateTime.now().toUtc(),
    );
  }

  Future<void> reset() async {
    _metadata = null;
    _layout = null;
    _hasStartedSession = false;
    _samples.clear();
    _adaptationEvents.clear();
    _metronomeEvents.clear();
    _state = const TrialRecordingState.idle();
  }

  Future<TrialSessionSummary> _stopInternal({
    required TrialRecordingPhase phase,
    required bool earlyStop,
    required String? earlyStopReason,
    TrialFeedback? feedback,
    TrialExternalQuestionnaireStatus? externalQuestionnaireStatus,
  }) async {
    final TrialSessionFileLayout layout = _requireLayout();
    final TrialSessionMetadata currentMetadata = _requireMetadata().copyWith(
      earlyStop: earlyStop,
      earlyStopReason: earlyStopReason,
      externalQuestionnaireStatus: externalQuestionnaireStatus ??
          _requireMetadata().externalQuestionnaireStatus,
    );

    try {
      await _fileWriter.writeJsonFile(
        file: layout.sessionMetadataJson,
        json: currentMetadata.toJson(),
      );

      final TrialSessionSummary summary = TrialSessionSummary.fromSamples(
        metadata: currentMetadata,
        samples: _samples,
        adaptationEvents: _adaptationEvents,
        feedback: feedback,
        externalQuestionnaireStatus: externalQuestionnaireStatus,
      );

      await _fileWriter.writeCsvWithHeader(
        file: layout.summaryCsv,
        header: TrialSessionSummary.csvHeader,
      );
      await _fileWriter.appendCsvRow(
        file: layout.summaryCsv,
        row: summary.toCsvRow(),
      );

      _metadata = currentMetadata;
      _state = _state.copyWith(
        phase: phase,
        endedAtUtc: DateTime.now().toUtc(),
        lastError: null,
      );

      return summary;
    } catch (error) {
      _state = _state.copyWith(
        phase: TrialRecordingPhase.error,
        lastError: error.toString(),
      );
      rethrow;
    }
  }

  void _ensureRecording() {
    if (_state.phase != TrialRecordingPhase.recording) {
      throw StateError('Trial recording is not active.');
    }
  }

  TrialSessionFileLayout _requireLayout() {
    final TrialSessionFileLayout? layout = _layout;
    if (layout == null) {
      throw StateError('Session layout is not initialized.');
    }
    return layout;
  }

  TrialSessionMetadata _requireMetadata() {
    final TrialSessionMetadata? metadata = _metadata;
    if (metadata == null) {
      throw StateError('Session metadata is not initialized.');
    }
    return metadata;
  }

  Future<void> _appendRawSample({
    required String fileName,
    required TrialSessionFileLayout layout,
    required List<Object?> row,
  }) async {
    final File file =
        File('${layout.rawDirectory.path}${Platform.pathSeparator}$fileName');
    await _fileWriter.appendCsvRow(
      file: file,
      row: row
          .map((value) => value == null ? '' : value.toString())
          .toList(growable: false),
    );
  }
}
