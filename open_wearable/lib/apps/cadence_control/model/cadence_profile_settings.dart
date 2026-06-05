enum AthleteGender {
  female,
  male,
  other,
}

class CadenceProfileSettings {
  final int age;
  final AthleteGender gender;
  final int maxHeartRate;
  final int manualTempoStepBpm;

  const CadenceProfileSettings({
    required this.age,
    required this.gender,
    required this.maxHeartRate,
    this.manualTempoStepBpm = 3,
  });

  const CadenceProfileSettings.defaults()
      : age = 30,
        gender = AthleteGender.other,
        maxHeartRate = 190,
        manualTempoStepBpm = 3;

  CadenceProfileSettings copyWith({
    int? age,
    AthleteGender? gender,
    int? maxHeartRate,
    int? manualTempoStepBpm,
  }) {
    return CadenceProfileSettings(
      age: age ?? this.age,
      gender: gender ?? this.gender,
      maxHeartRate: maxHeartRate ?? this.maxHeartRate,
      manualTempoStepBpm: manualTempoStepBpm ?? this.manualTempoStepBpm,
    );
  }
}
