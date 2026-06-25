import 'trial_csv_utils.dart';

class TrialFeedback {
  static const List<String> csvHeader = <String>[
    'timestamp_utc',
    'feeling_scale',
    'felt_arousal_scale',
    'rpe_cr10',
    'music_helpfulness_likert',
    'discomfort_likert',
    'tempo_change_noticeability_likert',
    'beat_synchronization_likert',
    'perceived_control_likert',
    'motivation_likert',
    'enjoyment_likert',
    'feedback_text',
  ];

  static const Object _unset = Object();

  final DateTime timestampUtc;

  /// Exact question labels and anchors must be finalized with supervisor.
  final int? feelingScale;

  /// Exact question labels and anchors must be finalized with supervisor.
  final int? feltArousalScale;

  /// Borg CR10 score, supporting half-step increments (e.g. 6.5).
  final double? rpeCr10;
  final int? musicHelpfulnessLikert;
  final int? discomfortLikert;
  final int? tempoChangeNoticeabilityLikert;
  final int? beatSynchronizationLikert;
  final int? perceivedControlLikert;
  final int? motivationLikert;
  final int? enjoymentLikert;
  final String? feedbackText;

  TrialFeedback({
    required this.timestampUtc,
    this.feelingScale,
    this.feltArousalScale,
    this.rpeCr10,
    this.musicHelpfulnessLikert,
    this.discomfortLikert,
    this.tempoChangeNoticeabilityLikert,
    this.beatSynchronizationLikert,
    this.perceivedControlLikert,
    this.motivationLikert,
    this.enjoymentLikert,
    this.feedbackText,
  }) {
    _validate();
  }

  TrialFeedback copyWith({
    Object? timestampUtc = _unset,
    Object? feelingScale = _unset,
    Object? feltArousalScale = _unset,
    Object? rpeCr10 = _unset,
    Object? musicHelpfulnessLikert = _unset,
    Object? discomfortLikert = _unset,
    Object? tempoChangeNoticeabilityLikert = _unset,
    Object? beatSynchronizationLikert = _unset,
    Object? perceivedControlLikert = _unset,
    Object? motivationLikert = _unset,
    Object? enjoymentLikert = _unset,
    Object? feedbackText = _unset,
  }) {
    return TrialFeedback(
      timestampUtc:
          timestampUtc == _unset ? this.timestampUtc : timestampUtc as DateTime,
      feelingScale:
          feelingScale == _unset ? this.feelingScale : feelingScale as int?,
      feltArousalScale: feltArousalScale == _unset
          ? this.feltArousalScale
          : feltArousalScale as int?,
      rpeCr10: rpeCr10 == _unset ? this.rpeCr10 : rpeCr10 as double?,
      musicHelpfulnessLikert: musicHelpfulnessLikert == _unset
          ? this.musicHelpfulnessLikert
          : musicHelpfulnessLikert as int?,
      discomfortLikert: discomfortLikert == _unset
          ? this.discomfortLikert
          : discomfortLikert as int?,
      tempoChangeNoticeabilityLikert: tempoChangeNoticeabilityLikert == _unset
          ? this.tempoChangeNoticeabilityLikert
          : tempoChangeNoticeabilityLikert as int?,
      beatSynchronizationLikert: beatSynchronizationLikert == _unset
          ? this.beatSynchronizationLikert
          : beatSynchronizationLikert as int?,
      perceivedControlLikert: perceivedControlLikert == _unset
          ? this.perceivedControlLikert
          : perceivedControlLikert as int?,
      motivationLikert: motivationLikert == _unset
          ? this.motivationLikert
          : motivationLikert as int?,
      enjoymentLikert: enjoymentLikert == _unset
          ? this.enjoymentLikert
          : enjoymentLikert as int?,
      feedbackText:
          feedbackText == _unset ? this.feedbackText : feedbackText as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'timestamp_utc': timestampUtc.toUtc().toIso8601String(),
      'feeling_scale': feelingScale,
      'felt_arousal_scale': feltArousalScale,
      'rpe_cr10': rpeCr10,
      'music_helpfulness_likert': musicHelpfulnessLikert,
      'discomfort_likert': discomfortLikert,
      'tempo_change_noticeability_likert': tempoChangeNoticeabilityLikert,
      'beat_synchronization_likert': beatSynchronizationLikert,
      'perceived_control_likert': perceivedControlLikert,
      'motivation_likert': motivationLikert,
      'enjoyment_likert': enjoymentLikert,
      'feedback_text': feedbackText,
    };
  }

  factory TrialFeedback.fromJson(Map<String, dynamic> json) {
    return TrialFeedback(
      timestampUtc: DateTime.parse(json['timestamp_utc'] as String).toUtc(),
      feelingScale: _toInt(json['feeling_scale']),
      feltArousalScale: _toInt(json['felt_arousal_scale']),
      rpeCr10: _toDouble(json['rpe_cr10']),
      musicHelpfulnessLikert: _toInt(json['music_helpfulness_likert']),
      discomfortLikert: _toInt(json['discomfort_likert']),
      tempoChangeNoticeabilityLikert:
          _toInt(json['tempo_change_noticeability_likert']),
      beatSynchronizationLikert: _toInt(json['beat_synchronization_likert']),
      perceivedControlLikert: _toInt(json['perceived_control_likert']),
      motivationLikert: _toInt(json['motivation_likert']),
      enjoymentLikert: _toInt(json['enjoyment_likert']),
      feedbackText: json['feedback_text'] as String?,
    );
  }

  List<String> toCsvRow() {
    return <Object?>[
      timestampUtc.toUtc().toIso8601String(),
      feelingScale,
      feltArousalScale,
      rpeCr10,
      musicHelpfulnessLikert,
      discomfortLikert,
      tempoChangeNoticeabilityLikert,
      beatSynchronizationLikert,
      perceivedControlLikert,
      motivationLikert,
      enjoymentLikert,
      feedbackText,
    ].map(TrialCsvUtils.escapeCsvValue).toList(growable: false);
  }

  void _validate() {
    _requireIntRange('feelingScale', feelingScale, -5, 5);
    _requireIntRange('feltArousalScale', feltArousalScale, 1, 6);
    _requireDoubleRange('rpeCr10', rpeCr10, 0, 10);

    _requireIntRange('musicHelpfulnessLikert', musicHelpfulnessLikert, 1, 5);
    _requireIntRange('discomfortLikert', discomfortLikert, 1, 5);
    _requireIntRange(
      'tempoChangeNoticeabilityLikert',
      tempoChangeNoticeabilityLikert,
      1,
      5,
    );
    _requireIntRange(
      'beatSynchronizationLikert',
      beatSynchronizationLikert,
      1,
      5,
    );
    _requireIntRange('perceivedControlLikert', perceivedControlLikert, 1, 5);
    _requireIntRange('motivationLikert', motivationLikert, 1, 5);
    _requireIntRange('enjoymentLikert', enjoymentLikert, 1, 5);
  }

  static void _requireIntRange(String name, int? value, int min, int max) {
    if (value == null) {
      return;
    }
    if (value < min || value > max) {
      throw ArgumentError.value(value, name, 'Expected range $min..$max.');
    }
  }

  static void _requireDoubleRange(
    String name,
    double? value,
    double min,
    double max,
  ) {
    if (value == null) {
      return;
    }
    if (value < min || value > max) {
      throw ArgumentError.value(value, name, 'Expected range $min..$max.');
    }
  }

  static int? _toInt(Object? value) {
    if (value is num) {
      return value.toInt();
    }
    return null;
  }

  static double? _toDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return null;
  }
}
