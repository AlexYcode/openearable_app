import 'package:flutter_test/flutter_test.dart';
import 'package:open_wearable/apps/cadence_control/model/heart_rate_zone.dart';

void main() {
  test('default target zone is Zone 3', () {
    expect(defaultTargetHeartRateZone, HeartRateZone.zone3);
    expect(defaultTargetHeartRateZone.label, 'Zone 3');
  });

  test('Zone 3 bounds calculate from effective HRmax', () {
    expect(HeartRateZone.zone3.lowerPercentage, 0.70);
    expect(HeartRateZone.zone3.upperPercentage, 0.80);
    expect(HeartRateZone.zone3.lowerBpmBound(190), 133);
    expect(HeartRateZone.zone3.upperBpmBound(190), 152);
    expect(HeartRateZone.zone3.bpmRangeLabel(190), '133-152 BPM');
  });

  test('Zone 3 center calculates correctly', () {
    expect(HeartRateZone.zone3.targetCenterBpm(190), 142.5);
  });

  test('Zone 1 spans 50-60% HRmax with a 55% center', () {
    expect(HeartRateZone.zone1.lowerPercentage, 0.50);
    expect(HeartRateZone.zone1.upperPercentage, 0.60);
    expect(HeartRateZone.zone1.percentageRangeLabel(), '50%-60% HRmax');
    expect(HeartRateZone.zone1.lowerBpmBound(200), 100);
    expect(HeartRateZone.zone1.upperBpmBound(200), 120);
    expect(HeartRateZone.zone1.targetCenterBpm(200), 110);
    expect(HeartRateZone.zone1.bpmRangeLabel(200), '100-120 BPM');
  });

  test('zone classification boundary cases', () {
    const hrmax = 200;

    expect(classifyHeartRateZone(119.9, hrmax), HeartRateZone.zone1);
    expect(classifyHeartRateZone(120, hrmax), HeartRateZone.zone2);
    expect(classifyHeartRateZone(140, hrmax), HeartRateZone.zone3);
    expect(classifyHeartRateZone(160, hrmax), HeartRateZone.zone4);
    expect(classifyHeartRateZone(180, hrmax), HeartRateZone.zone5);
  });
}
