import 'cadence_reading.dart';

abstract interface class CadenceDetector {
  CadenceReading? addSample(CadenceImuSample sample);

  void reset();
}

class CadenceImuSample {
  final int timestamp;
  final double ax;
  final double ay;
  final double az;
  final double? gx;
  final double? gy;
  final double? gz;

  const CadenceImuSample({
    required this.timestamp,
    required this.ax,
    required this.ay,
    required this.az,
    this.gx,
    this.gy,
    this.gz,
  });
}
