enum CadenceQuality {
  unavailable,
  poor,
  fair,
  good,
}

extension CadenceQualityX on CadenceQuality {
  bool get isValid => this != CadenceQuality.unavailable;

  bool get canControl =>
      this == CadenceQuality.good || this == CadenceQuality.fair;
}
