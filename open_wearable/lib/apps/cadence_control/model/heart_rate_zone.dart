enum HeartRateZone {
  zone1,
  zone2,
  zone3,
  zone4,
  zone5,
}

const HeartRateZone defaultTargetHeartRateZone = HeartRateZone.zone3;

extension HeartRateZonePresentation on HeartRateZone {
  String get label => switch (this) {
        HeartRateZone.zone1 => 'Zone 1',
        HeartRateZone.zone2 => 'Zone 2',
        HeartRateZone.zone3 => 'Zone 3',
        HeartRateZone.zone4 => 'Zone 4',
        HeartRateZone.zone5 => 'Zone 5',
      };

  String get description => switch (this) {
        HeartRateZone.zone1 => 'below 60% HRmax',
        HeartRateZone.zone2 => '60-70% HRmax',
        HeartRateZone.zone3 => '70-80% HRmax',
        HeartRateZone.zone4 => '80-90% HRmax',
        HeartRateZone.zone5 => '90% HRmax and above',
      };

  double get lowerPercentage => switch (this) {
        HeartRateZone.zone1 => 0.0,
        HeartRateZone.zone2 => 0.60,
        HeartRateZone.zone3 => 0.70,
        HeartRateZone.zone4 => 0.80,
        HeartRateZone.zone5 => 0.90,
      };

  double? get upperPercentage => switch (this) {
        HeartRateZone.zone1 => 0.60,
        HeartRateZone.zone2 => 0.70,
        HeartRateZone.zone3 => 0.80,
        HeartRateZone.zone4 => 0.90,
        HeartRateZone.zone5 => null,
      };

  double lowerBpmBound(int effectiveMaxHeartRate) =>
      effectiveMaxHeartRate * lowerPercentage;

  double? upperBpmBound(int effectiveMaxHeartRate) {
    final upper = upperPercentage;
    if (upper == null) {
      return null;
    }
    return effectiveMaxHeartRate * upper;
  }

  double targetCenterBpm(int effectiveMaxHeartRate) {
    final lower = lowerBpmBound(effectiveMaxHeartRate);
    final upper = upperBpmBound(effectiveMaxHeartRate);
    if (upper == null) {
      return lower + (effectiveMaxHeartRate * 0.05);
    }
    return (lower + upper) / 2.0;
  }

  String percentageRangeLabel() {
    final upper = upperPercentage;
    final lowerLabel = '${(lowerPercentage * 100).toStringAsFixed(0)}%';
    if (upper == null) {
      return '$lowerLabel HRmax and above';
    }
    return '$lowerLabel-${(upper * 100).toStringAsFixed(0)}% HRmax';
  }

  String bpmRangeLabel(int effectiveMaxHeartRate) {
    final lower = lowerBpmBound(effectiveMaxHeartRate).round();
    final upper = upperBpmBound(effectiveMaxHeartRate)?.round();
    if (upper == null) {
      return '$lower BPM and above';
    }
    return '$lower-$upper BPM';
  }
}

HeartRateZone classifyHeartRateZone(double bpm, int effectiveMaxHeartRate) {
  if (!bpm.isFinite || bpm < 0 || effectiveMaxHeartRate <= 0) {
    return defaultTargetHeartRateZone;
  }

  final ratio = bpm / effectiveMaxHeartRate;
  if (ratio < 0.60) {
    return HeartRateZone.zone1;
  }
  if (ratio < 0.70) {
    return HeartRateZone.zone2;
  }
  if (ratio < 0.80) {
    return HeartRateZone.zone3;
  }
  if (ratio < 0.90) {
    return HeartRateZone.zone4;
  }
  return HeartRateZone.zone5;
}
