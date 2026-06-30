enum TrialInterviewAudioStatus {
  disabled,
  ready,
  permissionDenied,
  recording,
  stopped,
  saved,
  skipped,
  error,
}

extension TrialInterviewAudioStatusSerialization on TrialInterviewAudioStatus {
  String get serializedLabel => switch (this) {
        TrialInterviewAudioStatus.disabled => 'disabled',
        TrialInterviewAudioStatus.ready => 'ready',
        TrialInterviewAudioStatus.permissionDenied => 'permission_denied',
        TrialInterviewAudioStatus.recording => 'recording',
        TrialInterviewAudioStatus.stopped => 'stopped',
        TrialInterviewAudioStatus.saved => 'saved',
        TrialInterviewAudioStatus.skipped => 'skipped',
        TrialInterviewAudioStatus.error => 'error',
      };

  static TrialInterviewAudioStatus? fromSerializedLabel(Object? value) {
    final String normalized = value?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'disabled' => TrialInterviewAudioStatus.disabled,
      'ready' => TrialInterviewAudioStatus.ready,
      'permission_denied' => TrialInterviewAudioStatus.permissionDenied,
      'recording' => TrialInterviewAudioStatus.recording,
      'stopped' => TrialInterviewAudioStatus.stopped,
      'saved' => TrialInterviewAudioStatus.saved,
      'skipped' => TrialInterviewAudioStatus.skipped,
      'error' => TrialInterviewAudioStatus.error,
      _ => null,
    };
  }
}

class TrialInterviewAudioMetadata {
  static const Object _unset = Object();

  final bool enabled;
  final bool consentConfirmed;
  final DateTime? recordingStartedAtUtc;
  final DateTime? recordingStoppedAtUtc;
  final int? durationMs;
  final String? requestedFormat;
  final String? actualFormat;
  final String? relativePath;
  final String? fileName;
  final String? mimeType;
  final int? sampleRateHz;
  final int? bitRate;
  final String? recorderBackend;
  final TrialInterviewAudioStatus status;
  final String? error;
  final String? notes;

  /// Android native Flutter recorder packages may support AAC/M4A more
  /// reliably than MP3; never fake a `.mp3` extension for a non-MP3 file.
  TrialInterviewAudioMetadata({
    this.enabled = false,
    this.consentConfirmed = false,
    this.recordingStartedAtUtc,
    this.recordingStoppedAtUtc,
    this.durationMs,
    this.requestedFormat,
    this.actualFormat,
    this.relativePath,
    this.fileName,
    this.mimeType,
    this.sampleRateHz,
    this.bitRate,
    this.recorderBackend,
    Object? status = _unset,
    String? error,
    this.notes,
  }) : status = _resolveStatus(
          status,
          enabled,
          consentConfirmed,
          fileName,
          actualFormat,
          recordingStartedAtUtc,
          recordingStoppedAtUtc,
          error,
        ),
        error = _resolveError(error, fileName, actualFormat);

  TrialInterviewAudioMetadata copyWith({
    Object? enabled = _unset,
    Object? consentConfirmed = _unset,
    Object? recordingStartedAtUtc = _unset,
    Object? recordingStoppedAtUtc = _unset,
    Object? durationMs = _unset,
    Object? requestedFormat = _unset,
    Object? actualFormat = _unset,
    Object? relativePath = _unset,
    Object? fileName = _unset,
    Object? mimeType = _unset,
    Object? sampleRateHz = _unset,
    Object? bitRate = _unset,
    Object? recorderBackend = _unset,
    Object? status = _unset,
    Object? error = _unset,
    Object? notes = _unset,
  }) {
    return TrialInterviewAudioMetadata(
      enabled: enabled == _unset ? this.enabled : enabled as bool,
      consentConfirmed: consentConfirmed == _unset
          ? this.consentConfirmed
          : consentConfirmed as bool,
      recordingStartedAtUtc: recordingStartedAtUtc == _unset
          ? this.recordingStartedAtUtc
          : recordingStartedAtUtc as DateTime?,
      recordingStoppedAtUtc: recordingStoppedAtUtc == _unset
          ? this.recordingStoppedAtUtc
          : recordingStoppedAtUtc as DateTime?,
      durationMs: durationMs == _unset ? this.durationMs : durationMs as int?,
      requestedFormat: requestedFormat == _unset
          ? this.requestedFormat
          : requestedFormat as String?,
      actualFormat:
          actualFormat == _unset ? this.actualFormat : actualFormat as String?,
      relativePath:
          relativePath == _unset ? this.relativePath : relativePath as String?,
      fileName: fileName == _unset ? this.fileName : fileName as String?,
      mimeType: mimeType == _unset ? this.mimeType : mimeType as String?,
      sampleRateHz: sampleRateHz == _unset
          ? this.sampleRateHz
          : sampleRateHz as int?,
      bitRate: bitRate == _unset ? this.bitRate : bitRate as int?,
      recorderBackend: recorderBackend == _unset
          ? this.recorderBackend
          : recorderBackend as String?,
      status: status == _unset
          ? this.status
          : status as TrialInterviewAudioStatus,
      error: error == _unset ? this.error : error as String?,
      notes: notes == _unset ? this.notes : notes as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'enabled': enabled,
      'consent_confirmed': consentConfirmed,
      'recording_started_at_utc':
          recordingStartedAtUtc?.toUtc().toIso8601String(),
      'recording_stopped_at_utc':
          recordingStoppedAtUtc?.toUtc().toIso8601String(),
      'duration_ms': durationMs,
      'requested_format': requestedFormat,
      'actual_format': actualFormat,
      'relative_path': relativePath,
      'file_name': fileName,
      'mime_type': mimeType,
      'sample_rate_hz': sampleRateHz,
      'bit_rate': bitRate,
      'recorder_backend': recorderBackend,
      'status': status.serializedLabel,
      'error': error,
      'notes': notes,
    };
  }

  factory TrialInterviewAudioMetadata.fromJson(Map<String, dynamic> json) {
    return TrialInterviewAudioMetadata(
      enabled: json['enabled'] as bool? ?? false,
      consentConfirmed: json['consent_confirmed'] as bool? ?? false,
      recordingStartedAtUtc: _toDateTime(json['recording_started_at_utc']),
      recordingStoppedAtUtc: _toDateTime(json['recording_stopped_at_utc']),
      durationMs: _toInt(json['duration_ms']),
      requestedFormat: json['requested_format'] as String?,
      actualFormat: json['actual_format'] as String?,
      relativePath: json['relative_path'] as String?,
      fileName: json['file_name'] as String?,
      mimeType: json['mime_type'] as String?,
      sampleRateHz: _toInt(json['sample_rate_hz']),
      bitRate: _toInt(json['bit_rate']),
      recorderBackend: json['recorder_backend'] as String?,
      status: TrialInterviewAudioStatusSerialization.fromSerializedLabel(
            json['status'],
          ) ??
          TrialInterviewAudioStatus.disabled,
      error: json['error'] as String?,
      notes: json['notes'] as String?,
    );
  }

  static TrialInterviewAudioStatus _resolveStatus(
    Object? status,
    bool enabled,
    bool consentConfirmed,
    String? fileName,
    String? actualFormat,
    DateTime? recordingStartedAtUtc,
    DateTime? recordingStoppedAtUtc,
    String? error,
  ) {
    final TrialInterviewAudioStatus? provided =
        TrialInterviewAudioStatusSerialization.fromSerializedLabel(status);
    if (provided != null) {
      if (error != null && provided != TrialInterviewAudioStatus.error) {
        return TrialInterviewAudioStatus.error;
      }
      if (_hasFakeMp3Extension(fileName, actualFormat)) {
        return TrialInterviewAudioStatus.error;
      }
      return provided;
    }

    if (!enabled) {
      return TrialInterviewAudioStatus.disabled;
    }
    if (error != null) {
      return TrialInterviewAudioStatus.error;
    }
    if (!consentConfirmed) {
      return TrialInterviewAudioStatus.skipped;
    }
    if (_hasFakeMp3Extension(fileName, actualFormat)) {
      return TrialInterviewAudioStatus.error;
    }
    if (recordingStartedAtUtc != null && recordingStoppedAtUtc == null) {
      return TrialInterviewAudioStatus.recording;
    }
    if (recordingStoppedAtUtc != null || fileName != null || actualFormat != null) {
      return TrialInterviewAudioStatus.saved;
    }
    return TrialInterviewAudioStatus.ready;
  }

  static String? _resolveError(
    String? error,
    String? fileName,
    String? actualFormat,
  ) {
    if (error != null) {
      return error;
    }
    if (_hasFakeMp3Extension(fileName, actualFormat)) {
      return 'Audio file name uses .mp3 but the actual format is not MP3.';
    }
    return null;
  }

  static bool _hasFakeMp3Extension(String? fileName, String? actualFormat) {
    final String normalizedFileName = fileName?.trim().toLowerCase() ?? '';
    final String normalizedActualFormat = actualFormat?.trim().toLowerCase() ?? '';
    return normalizedFileName.endsWith('.mp3') && normalizedActualFormat != 'mp3';
  }

  static DateTime? _toDateTime(Object? value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.parse(value).toUtc();
    }
    return null;
  }

  static int? _toInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return null;
  }
}
