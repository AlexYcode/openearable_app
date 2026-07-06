import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';
import 'package:open_wearable/apps/cadence_control/model/trial_feedback_mode.dart';

void main() {
  test('default feedback mode is in app', () {
    const settings = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
    );

    expect(settings.feedbackMode, TrialFeedbackMode.inAppAndExternal);
    expect(settings.feedbackMode.serializedLabel, 'in_app_and_external');
  });

  test('disabled feedback serializes and deserializes', () {
    expect(TrialFeedbackMode.disabled.serializedLabel, 'disabled');
    expect(
      TrialFeedbackModeSerialization.fromSerializedLabel('disabled'),
      TrialFeedbackMode.disabled,
    );
  });
}
