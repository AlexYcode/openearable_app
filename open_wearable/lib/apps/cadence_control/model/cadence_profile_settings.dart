enum AthleteGender {
  female,
  male,
  other,
}

class CadenceProfileSettings {
  final int age;
  final AthleteGender gender;
  final int maxHeartRate;

  const CadenceProfileSettings({
    required this.age,
    required this.gender,
    required this.maxHeartRate,
  });

  const CadenceProfileSettings.defaults()
      : age = 30,
        gender = AthleteGender.other,
        maxHeartRate = 190;

  CadenceProfileSettings copyWith({
    int? age,
    AthleteGender? gender,
    int? maxHeartRate,
  }) {
    return CadenceProfileSettings(
      age: age ?? this.age,
      gender: gender ?? this.gender,
      maxHeartRate: maxHeartRate ?? this.maxHeartRate,
    );
  }
}
