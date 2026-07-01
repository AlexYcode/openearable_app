enum CadenceDetectorMode {
  legacy,
  optimizedEarableJerk,
}

extension CadenceDetectorModeLabel on CadenceDetectorMode {
  String get label => switch (this) {
        CadenceDetectorMode.legacy => 'Legacy detector',
        CadenceDetectorMode.optimizedEarableJerk => 'Optimized earable IMU',
      };
}
