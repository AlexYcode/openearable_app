import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_zone.dart';

void main() {
  test('default target zone is Zone 3', () {
    expect(defaultTargetHeartRateZone, HeartRateZone.zone3);
    expect(defaultTargetHeartRateZone.label, 'Zone 3');
  });

  test('Zone 3 bounds calculate with Karvonen heart-rate reserve', () {
    expect(HeartRateZone.zone3.lowerPercentage, 0.70);
    expect(HeartRateZone.zone3.upperPercentage, 0.80);
    expect(
      HeartRateZone.zone3.lowerBpmBound(190, restingHeartRateBpm: 50),
      148,
    );
    expect(
      HeartRateZone.zone3.upperBpmBound(190, restingHeartRateBpm: 50),
      162,
    );
    expect(
      HeartRateZone.zone3.bpmRangeLabel(190, restingHeartRateBpm: 50),
      '148-162 BPM',
    );
  });

  test('Zone 3 center calculates with Karvonen heart-rate reserve', () {
    expect(
      HeartRateZone.zone3.targetCenterBpm(190, restingHeartRateBpm: 50),
      155,
    );
  });

  test('Zone 1 spans 50-60% HR reserve with a 55% center', () {
    expect(HeartRateZone.zone1.lowerPercentage, 0.50);
    expect(HeartRateZone.zone1.upperPercentage, 0.60);
    expect(
      HeartRateZone.zone1.percentageRangeLabel(),
      '50%-60% HR reserve',
    );
    expect(
      HeartRateZone.zone1.lowerBpmBound(200, restingHeartRateBpm: 50),
      125,
    );
    expect(
      HeartRateZone.zone1.upperBpmBound(200, restingHeartRateBpm: 50),
      140,
    );
    expect(
      HeartRateZone.zone1.targetCenterBpm(200, restingHeartRateBpm: 50),
      132.5,
    );
    expect(
      HeartRateZone.zone1.bpmRangeLabel(200, restingHeartRateBpm: 50),
      '125-140 BPM',
    );
  });

  test('zone classification boundary cases use Karvonen heart-rate reserve', () {
    const hrmax = 200;
    const hrrest = 50;

    expect(
      classifyHeartRateZone(139.9, hrmax, restingHeartRateBpm: hrrest),
      HeartRateZone.zone1,
    );
    expect(
      classifyHeartRateZone(140, hrmax, restingHeartRateBpm: hrrest),
      HeartRateZone.zone2,
    );
    expect(
      classifyHeartRateZone(155, hrmax, restingHeartRateBpm: hrrest),
      HeartRateZone.zone3,
    );
    expect(
      classifyHeartRateZone(170, hrmax, restingHeartRateBpm: hrrest),
      HeartRateZone.zone4,
    );
    expect(
      classifyHeartRateZone(185, hrmax, restingHeartRateBpm: hrrest),
      HeartRateZone.zone5,
    );
  });

  test('missing resting heart rate falls back to HRmax percentage math', () {
    expect(HeartRateZone.zone3.lowerBpmBound(190), 133);
    expect(HeartRateZone.zone3.upperBpmBound(190), 152);
    expect(HeartRateZone.zone3.targetCenterBpm(190), 142.5);
    expect(classifyHeartRateZone(140, 200), HeartRateZone.zone3);
  });
}
