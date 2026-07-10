enum CadenceAudioOutputMode {
  off,
  metronomeOnly,
  assetAudioWithMetronome,
  assetAudioOnly,
}

extension CadenceAudioOutputModeLabel on CadenceAudioOutputMode {
  String get label => switch (this) {
        CadenceAudioOutputMode.off => 'Off',
        CadenceAudioOutputMode.metronomeOnly => 'Metronome only',
        CadenceAudioOutputMode.assetAudioWithMetronome => 'Music + metronome',
        CadenceAudioOutputMode.assetAudioOnly => 'Music only',
      };

  String get serializedLabel => switch (this) {
        CadenceAudioOutputMode.off => 'off',
        CadenceAudioOutputMode.metronomeOnly => 'metronome_only',
        CadenceAudioOutputMode.assetAudioWithMetronome =>
          'asset_audio_with_metronome',
        CadenceAudioOutputMode.assetAudioOnly => 'asset_audio_only',
      };

  bool get wantsAssetAudio =>
      this == CadenceAudioOutputMode.assetAudioOnly ||
      this == CadenceAudioOutputMode.assetAudioWithMetronome;

  bool get wantsMetronome =>
      this == CadenceAudioOutputMode.metronomeOnly ||
      this == CadenceAudioOutputMode.assetAudioWithMetronome;
}

class MetronomeSoundAsset {
  final String id;
  final String assetPath;
  final String label;

  const MetronomeSoundAsset({
    required this.id,
    required this.assetPath,
    required this.label,
  });
}

abstract final class MetronomeSoundCatalog {
  static const String defaultMainAssetId = 'click_main';
  static const String defaultAccentAssetId = 'click_accent';

  static const List<MetronomeSoundAsset> all = <MetronomeSoundAsset>[
    MetronomeSoundAsset(
      id: defaultMainAssetId,
      assetPath: 'lib/apps/cadence_control/assets/metronome/click_main.wav',
      label: 'Click main',
    ),
    MetronomeSoundAsset(
      id: defaultAccentAssetId,
      assetPath: 'lib/apps/cadence_control/assets/metronome/click_accent.wav',
      label: 'Click accent',
    ),
  ];

  static MetronomeSoundAsset byIdOrDefault(
    String id, {
    required bool accent,
  }) {
    final fallbackId = accent ? defaultAccentAssetId : defaultMainAssetId;
    return all.firstWhere(
      (asset) => asset.id == id,
      orElse: () => all.firstWhere((asset) => asset.id == fallbackId),
    );
  }
}
