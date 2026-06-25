import 'dart:math';

enum TrialSessionIdFieldSafety {
  windowsSafe,
}

class TrialSessionId {
  static const Object _unset = Object();

  final String participantId;
  final int sessionSequenceNumber;
  final DateTime startedAtUtc;
  final String condition;
  final String randomSessionSuffix;
  final String sessionId;

  TrialSessionId({
    required this.participantId,
    required this.sessionSequenceNumber,
    required this.startedAtUtc,
    required this.condition,
    required this.randomSessionSuffix,
    required this.sessionId,
  });

  factory TrialSessionId.create({
    required String participantId,
    required int sessionSequenceNumber,
    required DateTime startedAtUtc,
    required String condition,
    String? randomSessionSuffix,
    Random? random,
  }) {
    final DateTime utc = startedAtUtc.toUtc();
    final String safeParticipant = sanitizeForPath(participantId);
    final String safeCondition = sanitizeForPath(condition);
    final String suffix = sanitizeForPath(
      randomSessionSuffix ?? _generateSuffix(random: random),
    );

    final String timestamp = _formatTimestampUtc(utc);
    final String sequence = sessionSequenceNumber.toString().padLeft(2, '0');
    final String sessionId =
        '${timestamp}_${safeParticipant}_S${sequence}_${safeCondition}_$suffix';

    return TrialSessionId(
      participantId: safeParticipant,
      sessionSequenceNumber: sessionSequenceNumber,
      startedAtUtc: utc,
      condition: safeCondition,
      randomSessionSuffix: suffix,
      sessionId: sanitizeForPath(sessionId),
    );
  }

  TrialSessionId copyWith({
    Object? participantId = _unset,
    Object? sessionSequenceNumber = _unset,
    Object? startedAtUtc = _unset,
    Object? condition = _unset,
    Object? randomSessionSuffix = _unset,
    Object? sessionId = _unset,
  }) {
    return TrialSessionId(
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      sessionSequenceNumber: sessionSequenceNumber == _unset
          ? this.sessionSequenceNumber
          : sessionSequenceNumber as int,
      startedAtUtc:
          startedAtUtc == _unset ? this.startedAtUtc : startedAtUtc as DateTime,
      condition: condition == _unset ? this.condition : condition as String,
      randomSessionSuffix: randomSessionSuffix == _unset
          ? this.randomSessionSuffix
          : randomSessionSuffix as String,
      sessionId: sessionId == _unset ? this.sessionId : sessionId as String,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'participant_id': participantId,
      'session_sequence_number': sessionSequenceNumber,
      'started_at_utc': startedAtUtc.toUtc().toIso8601String(),
      'condition': condition,
      'random_session_suffix': randomSessionSuffix,
      'session_id': sessionId,
    };
  }

  factory TrialSessionId.fromJson(Map<String, dynamic> json) {
    return TrialSessionId(
      participantId: json['participant_id'] as String,
      sessionSequenceNumber: (json['session_sequence_number'] as num).toInt(),
      startedAtUtc: DateTime.parse(json['started_at_utc'] as String).toUtc(),
      condition: json['condition'] as String,
      randomSessionSuffix: json['random_session_suffix'] as String,
      sessionId: json['session_id'] as String,
    );
  }

  static String sanitizeForPath(String input) {
    final String trimmed = input.trim();
    final String replaced = trimmed
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return replaced.replaceAll(RegExp(r'_+'), '_');
  }

  static bool isWindowsFileSafe(String value) {
    return !RegExp(r'[<>:"/\\|?*]').hasMatch(value);
  }

  static String _formatTimestampUtc(DateTime value) {
    final DateTime utc = value.toUtc();
    String twoDigits(int number) => number.toString().padLeft(2, '0');

    return '${utc.year.toString().padLeft(4, '0')}'
        '${twoDigits(utc.month)}'
        '${twoDigits(utc.day)}T'
        '${twoDigits(utc.hour)}'
        '${twoDigits(utc.minute)}'
        '${twoDigits(utc.second)}Z';
  }

  static String _generateSuffix({Random? random}) {
    final Random rng = random ?? _buildRandom();
    const String alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < 4; i++) {
      buffer.write(alphabet[rng.nextInt(alphabet.length)]);
    }

    return buffer.toString();
  }

  static Random _buildRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random(DateTime.now().millisecondsSinceEpoch);
    }
  }
}
