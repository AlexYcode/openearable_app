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
        HeartRateZone.zone1 => '50-60% HR reserve',
        HeartRateZone.zone2 => '60-70% HR reserve',
        HeartRateZone.zone3 => '70-80% HR reserve',
        HeartRateZone.zone4 => '80-90% HR reserve',
        HeartRateZone.zone5 => '90% HR reserve and above',
      };

  double get lowerPercentage => switch (this) {
        HeartRateZone.zone1 => 0.50,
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

  double _targetBpm(
    int effectiveMaxHeartRate,
    double intensity, {
    int? restingHeartRateBpm,
  }) {
    final restingHeartRate = _validRestingHeartRate(restingHeartRateBpm);
    final heartRateReserve = effectiveMaxHeartRate - restingHeartRate;
    if (heartRateReserve <= 0) {
      return effectiveMaxHeartRate * intensity;
    }
    return (heartRateReserve * intensity) + restingHeartRate;
  }

  double lowerBpmBound(
    int effectiveMaxHeartRate, {
    int? restingHeartRateBpm,
  }) =>
      _targetBpm(
        effectiveMaxHeartRate,
        lowerPercentage,
        restingHeartRateBpm: restingHeartRateBpm,
      );

  double? upperBpmBound(
    int effectiveMaxHeartRate, {
    int? restingHeartRateBpm,
  }) {
    final upper = upperPercentage;
    if (upper == null) {
      return null;
    }
    return _targetBpm(
      effectiveMaxHeartRate,
      upper,
      restingHeartRateBpm: restingHeartRateBpm,
    );
  }

  double targetCenterBpm(
    int effectiveMaxHeartRate, {
    int? restingHeartRateBpm,
  }) {
    final lower = lowerBpmBound(
      effectiveMaxHeartRate,
      restingHeartRateBpm: restingHeartRateBpm,
    );
    final upper = upperBpmBound(
      effectiveMaxHeartRate,
      restingHeartRateBpm: restingHeartRateBpm,
    );
    if (upper == null) {
      return _targetBpm(
        effectiveMaxHeartRate,
        lowerPercentage + 0.05,
        restingHeartRateBpm: restingHeartRateBpm,
      );
    }
    return (lower + upper) / 2.0;
  }

  String percentageRangeLabel() {
    final upper = upperPercentage;
    final lowerLabel = '${(lowerPercentage * 100).toStringAsFixed(0)}%';
    if (upper == null) {
      return '$lowerLabel HR reserve and above';
    }
    return '$lowerLabel-${(upper * 100).toStringAsFixed(0)}% HR reserve';
  }

  String bpmRangeLabel(
    int effectiveMaxHeartRate, {
    int? restingHeartRateBpm,
  }) {
    final lower = lowerBpmBound(
      effectiveMaxHeartRate,
      restingHeartRateBpm: restingHeartRateBpm,
    ).round();
    final upper = upperBpmBound(
      effectiveMaxHeartRate,
      restingHeartRateBpm: restingHeartRateBpm,
    )?.round();
    if (upper == null) {
      return '$lower BPM and above';
    }
    return '$lower-$upper BPM';
  }
}

int _validRestingHeartRate(int? restingHeartRateBpm) {
  final restingHeartRate = restingHeartRateBpm;
  if (restingHeartRate == null || restingHeartRate <= 0) {
    return 0;
  }
  return restingHeartRate;
}

HeartRateZone classifyHeartRateZone(
  double bpm,
  int effectiveMaxHeartRate, {
  int? restingHeartRateBpm,
}) {
  if (!bpm.isFinite || bpm < 0 || effectiveMaxHeartRate <= 0) {
    return defaultTargetHeartRateZone;
  }

  final restingHeartRate = _validRestingHeartRate(restingHeartRateBpm);
  final heartRateReserve = effectiveMaxHeartRate - restingHeartRate;
  if (heartRateReserve <= 0) {
    return defaultTargetHeartRateZone;
  }

  final ratio = (bpm - restingHeartRate) / heartRateReserve;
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
