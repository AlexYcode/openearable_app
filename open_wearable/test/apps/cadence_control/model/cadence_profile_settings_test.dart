import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/cadence_profile_settings.dart';

void main() {
  test('default manualTempoStepBpm is 3', () {
    const s = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
      maxHeartRate: 190,
    );
    expect(s.manualTempoStepBpm, 3);
  });

  test('copyWith updates manualTempoStepBpm', () {
    const s = CadenceProfileSettings(
      age: 30,
      gender: AthleteGender.other,
      maxHeartRate: 190,
    );
    final next = s.copyWith(manualTempoStepBpm: 5);
    expect(next.manualTempoStepBpm, 5);
  });
}
