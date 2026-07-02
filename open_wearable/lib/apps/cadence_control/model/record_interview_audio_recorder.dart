import 'dart:async';
import 'dart:io';

import 'package:record/record.dart';

import 'interview_audio_recorder.dart';
import 'trial_interview_audio_metadata.dart';

class RecordInterviewAudioRecorder implements InterviewAudioRecorder {
  final AudioRecorder _record;
  final StreamController<TrialInterviewAudioMetadata> _stateController =
      StreamController<TrialInterviewAudioMetadata>.broadcast();

  TrialInterviewAudioMetadata _state;
  Directory? _sessionDirectory;
  String? _outputPath;

  RecordInterviewAudioRecorder({AudioRecorder? record})
      : _record = record ?? AudioRecorder(),
        _state = TrialInterviewAudioMetadata(
          enabled: true,
          consentConfirmed: false,
          status: TrialInterviewAudioStatus.ready,
        );

  @override
  Stream<TrialInterviewAudioMetadata> get stateStream =>
      _stateController.stream;

  @override
  TrialInterviewAudioMetadata get state => _state;

  @override
  Future<bool> hasPermission() => _record.hasPermission();

  @override
  Future<TrialInterviewAudioMetadata> start({
    required String sessionId,
    required Directory sessionDirectory,
    String requestedFormat = 'mp3',
  }) async {
    if (_state.status == TrialInterviewAudioStatus.recording) {
      throw StateError('Interview audio is already recording.');
    }

    final bool permitted = await hasPermission();
    if (!permitted) {
      return _emit(
        _state.copyWith(
          status: TrialInterviewAudioStatus.permissionDenied,
          error: 'Microphone permission was not granted.',
          requestedFormat: requestedFormat,
        ),
      );
    }

    final Directory audioDirectory = Directory(
      '${sessionDirectory.path}${Platform.pathSeparator}interview_audio',
    );
    if (!await audioDirectory.exists()) {
      await audioDirectory.create(recursive: true);
    }

    final String actualFormat = 'm4a';
    final String fileName =
        '${_safeFileStem(sessionId)}_interview_audio.$actualFormat';
    final File outputFile =
        File('${audioDirectory.path}${Platform.pathSeparator}$fileName');

    _sessionDirectory = sessionDirectory;
    _outputPath = outputFile.path;

    final TrialInterviewAudioMetadata nextState = _state.copyWith(
      enabled: true,
      consentConfirmed: true,
      recordingStartedAtUtc: DateTime.now().toUtc(),
      recordingStoppedAtUtc: null,
      durationMs: null,
      requestedFormat: requestedFormat,
      actualFormat: actualFormat,
      relativePath: _relativePath(sessionDirectory, outputFile),
      fileName: fileName,
      mimeType: 'audio/mp4',
      sampleRateHz: 44100,
      bitRate: 128000,
      recorderBackend: 'record',
      status: TrialInterviewAudioStatus.recording,
      error: null,
    );
    _emit(nextState);

    try {
      await _record.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          numChannels: 1,
          sampleRate: 44100,
          bitRate: 128000,
        ),
        path: outputFile.path,
      );
      return _state;
    } catch (error) {
      _outputPath = null;
      return _emit(
        nextState.copyWith(
          status: TrialInterviewAudioStatus.error,
          error: error.toString(),
        ),
      );
    }
  }

  @override
  Future<TrialInterviewAudioMetadata> stop() async {
    if (_state.status != TrialInterviewAudioStatus.recording) {
      return _state;
    }

    final String? savedPath = await _record.stop();
    final String? filePath = savedPath ?? _outputPath;
    final File? savedFile = filePath == null ? null : File(filePath);
    final bool exists = savedFile != null && await savedFile.exists();
    final DateTime stoppedAt = DateTime.now().toUtc();
    final int? durationMs =
        _durationMs(_state.recordingStartedAtUtc, stoppedAt);

    return _emit(
      _state.copyWith(
        recordingStoppedAtUtc: stoppedAt,
        durationMs: durationMs,
        relativePath: filePath == null || _sessionDirectory == null
            ? _state.relativePath
            : _relativePath(_sessionDirectory!, File(filePath)),
        fileName: savedFile == null
            ? _state.fileName
            : savedFile.path.split(Platform.pathSeparator).last,
        status: exists
            ? TrialInterviewAudioStatus.saved
            : TrialInterviewAudioStatus.stopped,
        error: exists
            ? null
            : 'Recorder stopped but no saved audio file was found.',
      ),
    );
  }

  @override
  Future<TrialInterviewAudioMetadata> cancel() async {
    final String? outputPath = _outputPath;
    try {
      if (_state.status == TrialInterviewAudioStatus.recording) {
        await _record.cancel();
      }
      if (outputPath != null) {
        final File outputFile = File(outputPath);
        if (await outputFile.exists()) {
          await outputFile.delete();
        }
      }
    } catch (error) {
      return _emit(
        _state.copyWith(
          status: TrialInterviewAudioStatus.error,
          error: error.toString(),
        ),
      );
    } finally {
      _outputPath = null;
    }

    return _emit(
      _state.copyWith(
        recordingStoppedAtUtc: DateTime.now().toUtc(),
        durationMs: _durationMs(
          _state.recordingStartedAtUtc,
          DateTime.now().toUtc(),
        ),
        status: TrialInterviewAudioStatus.skipped,
        error: null,
      ),
    );
  }

  @override
  Future<void> dispose() async {
    await _stateController.close();
    await _record.dispose();
  }

  TrialInterviewAudioMetadata _emit(TrialInterviewAudioMetadata next) {
    _state = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
    return next;
  }

  static int? _durationMs(DateTime? startedAtUtc, DateTime stoppedAtUtc) {
    if (startedAtUtc == null) {
      return null;
    }
    return stoppedAtUtc.difference(startedAtUtc).inMilliseconds;
  }

  static String _safeFileStem(String sessionId) {
    return sessionId.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  }

  static String? _relativePath(Directory sessionDirectory, File file) {
    final String sessionPath = sessionDirectory.path.replaceAll('\\', '/');
    final String filePath = file.path.replaceAll('\\', '/');
    if (!filePath.startsWith(sessionPath)) {
      return filePath;
    }
    return filePath.substring(sessionPath.length + 1);
  }
}
