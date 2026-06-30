enum TrialFeedbackMode {
  disabled,
  inApp,
  externalQuestionnaire,
  inAppAndExternal,
}

extension TrialFeedbackModeSerialization on TrialFeedbackMode {
  String get serializedLabel => switch (this) {
        TrialFeedbackMode.disabled => 'disabled',
        TrialFeedbackMode.inApp => 'in_app',
        TrialFeedbackMode.externalQuestionnaire => 'external_questionnaire',
        TrialFeedbackMode.inAppAndExternal => 'in_app_and_external',
      };

  static TrialFeedbackMode? fromSerializedLabel(Object? value) {
    final String normalized = value?.toString().trim().toLowerCase() ?? '';
    return switch (normalized) {
      'disabled' => TrialFeedbackMode.disabled,
      'in_app' => TrialFeedbackMode.inApp,
      'external_questionnaire' => TrialFeedbackMode.externalQuestionnaire,
      'in_app_and_external' => TrialFeedbackMode.inAppAndExternal,
      _ => null,
    };
  }
}
