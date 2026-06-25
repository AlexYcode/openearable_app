import 'dart:math';

enum TrialParticipantIdMode {
  randomShort,
  sequential,
}

class TrialParticipantRef {
  static const Object _unset = Object();

  final String participantId;

  /// Pseudonymisation is not anonymisation; participant mapping must be stored
  /// separately and access-controlled.
  final TrialParticipantIdMode participantIdMode;
  final DateTime createdAtUtc;
  final String? notes;

  TrialParticipantRef({
    required this.participantId,
    required this.participantIdMode,
    required this.createdAtUtc,
    this.notes,
  }) {
    if (participantId.trim().isEmpty) {
      throw ArgumentError.value(
        participantId,
        'participantId',
        'Cannot be empty.',
      );
    }
  }

  TrialParticipantRef copyWith({
    Object? participantId = _unset,
    Object? participantIdMode = _unset,
    Object? createdAtUtc = _unset,
    Object? notes = _unset,
  }) {
    return TrialParticipantRef(
      participantId: participantId == _unset
          ? this.participantId
          : participantId as String,
      participantIdMode: participantIdMode == _unset
          ? this.participantIdMode
          : participantIdMode as TrialParticipantIdMode,
      createdAtUtc:
          createdAtUtc == _unset ? this.createdAtUtc : createdAtUtc as DateTime,
      notes: notes == _unset ? this.notes : notes as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'participant_id': participantId,
      'participant_id_mode': participantIdMode.name,
      'created_at_utc': createdAtUtc.toUtc().toIso8601String(),
      'notes': notes,
    };
  }

  factory TrialParticipantRef.fromJson(Map<String, dynamic> json) {
    return TrialParticipantRef(
      participantId: json['participant_id'] as String,
      participantIdMode: TrialParticipantIdMode.values.firstWhere(
        (TrialParticipantIdMode mode) =>
            mode.name == json['participant_id_mode'],
        orElse: () => TrialParticipantIdMode.randomShort,
      ),
      createdAtUtc: DateTime.parse(json['created_at_utc'] as String).toUtc(),
      notes: json['notes'] as String?,
    );
  }

  static String generateRandomShortId({
    String prefix = 'P',
    int length = 4,
    Random? random,
  }) {
    if (length <= 0) {
      throw ArgumentError.value(length, 'length', 'Must be > 0.');
    }

    final Random rng = random ?? _buildRandom();
    const String alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final StringBuffer buffer = StringBuffer(prefix);

    for (int i = 0; i < length; i++) {
      buffer.write(alphabet[rng.nextInt(alphabet.length)]);
    }

    return buffer.toString();
  }

  static Random _buildRandom() {
    try {
      return Random.secure();
    } catch (_) {
      return Random(DateTime.now().microsecondsSinceEpoch);
    }
  }
}
