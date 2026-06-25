enum TrialRecordingPhase {
  idle,
  recording,
  completed,
  earlyStopped,
  abandoned,
  error,
}

class TrialRecordingState {
  static const Object _unset = Object();

  final TrialRecordingPhase phase;
  final String? sessionDirectoryPath;
  final String? lastError;
  final int sampleCount;
  final int adaptationEventCount;
  final DateTime? startedAtUtc;
  final DateTime? endedAtUtc;

  const TrialRecordingState({
    required this.phase,
    required this.sessionDirectoryPath,
    required this.lastError,
    required this.sampleCount,
    required this.adaptationEventCount,
    required this.startedAtUtc,
    required this.endedAtUtc,
  });

  const TrialRecordingState.idle()
      : phase = TrialRecordingPhase.idle,
        sessionDirectoryPath = null,
        lastError = null,
        sampleCount = 0,
        adaptationEventCount = 0,
        startedAtUtc = null,
        endedAtUtc = null;

  TrialRecordingState copyWith({
    Object? phase = _unset,
    Object? sessionDirectoryPath = _unset,
    Object? lastError = _unset,
    Object? sampleCount = _unset,
    Object? adaptationEventCount = _unset,
    Object? startedAtUtc = _unset,
    Object? endedAtUtc = _unset,
  }) {
    return TrialRecordingState(
      phase: phase == _unset ? this.phase : phase as TrialRecordingPhase,
      sessionDirectoryPath: sessionDirectoryPath == _unset
          ? this.sessionDirectoryPath
          : sessionDirectoryPath as String?,
      lastError: lastError == _unset ? this.lastError : lastError as String?,
      sampleCount:
          sampleCount == _unset ? this.sampleCount : sampleCount as int,
      adaptationEventCount: adaptationEventCount == _unset
          ? this.adaptationEventCount
          : adaptationEventCount as int,
      startedAtUtc: startedAtUtc == _unset
          ? this.startedAtUtc
          : startedAtUtc as DateTime?,
      endedAtUtc:
          endedAtUtc == _unset ? this.endedAtUtc : endedAtUtc as DateTime?,
    );
  }
}
