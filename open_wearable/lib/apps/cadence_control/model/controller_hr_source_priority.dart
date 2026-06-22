/// Priority for choosing which heart-rate source to use for the controller.
enum ControllerHrSourcePriority {
  /// Prefer Polar H10 when available, else OpenEarable, else none.
  polarFirst,

  /// Prefer OpenEarable PPG when available, else Polar, else none.
  openEarableFirst,

  /// Only use Polar; otherwise no HR.
  polarOnly,

  /// Only use OpenEarable; otherwise no HR.
  openEarableOnly,

  /// Choose the best available: prefer Polar, else OpenEarable, else none.
  bestAvailable,
}

extension ControllerHrSourcePriorityLabel on ControllerHrSourcePriority {
  String get shortLabel => switch (this) {
        ControllerHrSourcePriority.polarFirst => 'Polar first',
        ControllerHrSourcePriority.openEarableFirst => 'OpenEarable first',
        ControllerHrSourcePriority.polarOnly => 'Polar only',
        ControllerHrSourcePriority.openEarableOnly => 'OpenEarable only',
        ControllerHrSourcePriority.bestAvailable => 'Best available',
      };
}
