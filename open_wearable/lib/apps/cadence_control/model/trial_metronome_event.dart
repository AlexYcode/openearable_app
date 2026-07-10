import 'trial_csv_utils.dart';

enum TrialMetronomeEventType {
  tick,
  warning,
}

extension TrialMetronomeEventTypeLabel on TrialMetronomeEventType {
  String get serializedLabel => switch (this) {
        TrialMetronomeEventType.tick => 'tick',
        TrialMetronomeEventType.warning => 'warning',
      };
}

class TrialMetronomeEvent {
  static const List<String> csvHeader = <String>[
    'utc_timestamp',
    'session_elapsed_ms',
    'participant_id',
    'session_id',
    'phase',
    'condition',
    'event_type',
    'tick',
    'is_accent',
    'metronome_bpm',
    'time_signature',
    'audio_output_mode',
    'message',
  ];

  final DateTime utcTimestamp;
  final int? sessionElapsedMs;
  final String participantId;
  final String sessionId;
  final String? phase;
  final String? condition;
  final TrialMetronomeEventType eventType;
  final int? tick;
  final bool? isAccent;
  final int? metronomeBpm;
  final int? timeSignature;
  final String? audioOutputMode;
  final String? message;

  const TrialMetronomeEvent({
    required this.utcTimestamp,
    required this.participantId,
    required this.sessionId,
    required this.eventType,
    this.sessionElapsedMs,
    this.phase,
    this.condition,
    this.tick,
    this.isAccent,
    this.metronomeBpm,
    this.timeSignature,
    this.audioOutputMode,
    this.message,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'utc_timestamp': utcTimestamp.toUtc().toIso8601String(),
      'session_elapsed_ms': sessionElapsedMs,
      'participant_id': participantId,
      'session_id': sessionId,
      'phase': phase,
      'condition': condition,
      'event_type': eventType.serializedLabel,
      'tick': tick,
      'is_accent': isAccent,
      'metronome_bpm': metronomeBpm,
      'time_signature': timeSignature,
      'audio_output_mode': audioOutputMode,
      'message': message,
    };
  }

  List<String> toCsvRow() {
    return <Object?>[
      utcTimestamp.toUtc().toIso8601String(),
      sessionElapsedMs,
      participantId,
      sessionId,
      phase,
      condition,
      eventType.serializedLabel,
      tick,
      isAccent,
      metronomeBpm,
      timeSignature,
      audioOutputMode,
      message,
    ].map(TrialCsvUtils.escapeCsvValue).toList(growable: false);
  }
}
