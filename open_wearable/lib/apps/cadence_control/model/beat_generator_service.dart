import 'dart:math';

/// Enum for beat generator patterns.
enum BeatGeneratorPattern {
  /// Simple metronome click (~1kHz sine tone).
  click,

  /// Kick drum sound (bass-heavy pitch slide).
  kick,

  /// Snare drum sound (noise burst).
  snare,
}

/// MVP beat generator for cadence control audio.
///
/// Generates simple PCM waveforms for metronome/click patterns without
/// requiring heavy synthesis dependencies. Outputs can be played via
/// just_audio or pre-rendered as WAV files.
///
/// For MVP: Uses simple sine/noise waveforms:
/// - Click: 1kHz sine with envelope
/// - Kick: 100-200Hz pitch-shifted sine
/// - Snare: Filtered noise
///
/// In a full implementation, pre-render these as .wav assets or use
/// a lightweight synthesis library.
class BeatGeneratorService {
  /// Current beat pattern.
  BeatGeneratorPattern pattern;

  /// Beats per minute for timing calculations.
  int bpm;

  /// Accent every N beats (1 = no accent, 2 = every other, etc.).
  int accentEveryNBeats;

  /// Volume level (0.0 to 1.0).
  double volume;

  /// If true, generate one beat per step (quarter note).
  /// If false, generate one beat per measure.
  bool oneBeatPerStep;

  BeatGeneratorService({
    this.pattern = BeatGeneratorPattern.click,
    this.bpm = 120,
    this.accentEveryNBeats = 1,
    this.volume = 0.5,
    this.oneBeatPerStep = true,
  });

  /// Generate a PCM buffer for a single beat.
  /// Returns raw PCM data as unsigned 8-bit integers (0-255).
  ///
  /// [isAccent]: If true, generate an accented (louder/longer) beat.
  /// [sampleRate]: Audio sample rate in Hz (44100 or 48000 typical).
  List<int> generateBeatPcm({
    required bool isAccent,
    int sampleRate = 44100,
  }) {
    final accentVolume = volume * (isAccent ? 1.2 : 1.0).clamp(0.0, 1.0);

    return switch (pattern) {
      BeatGeneratorPattern.click => _generateClickPcm(
          accentVolume,
          sampleRate,
        ),
      BeatGeneratorPattern.kick => _generateKickPcm(
          accentVolume,
          sampleRate,
        ),
      BeatGeneratorPattern.snare => _generateSnarePcm(
          accentVolume,
          sampleRate,
        ),
    };
  }

  /// Generate a click sound (high-frequency sine tone, approximately 50ms).
  List<int> _generateClickPcm(double volume, int sampleRate) {
    const frequency = 1000.0; // 1 kHz
    const durationMs = 50;
    final durationSamples = (sampleRate * durationMs / 1000).toInt();

    final buffer = <int>[];
    for (int i = 0; i < durationSamples; i++) {
      final t = i / sampleRate;
      // Linear fade-out envelope.
      final envelope = 1.0 - (i / durationSamples);
      // Simple sine wave with amplitude modulation.
      final sample = (sin(2 * pi * frequency * t) * envelope * volume * 127)
          .toInt()
          .clamp(0, 255);
      buffer.add(sample);
    }

    return buffer;
  }

  /// Generate a kick drum sound (low-frequency pitch-bent sine, ~100ms).
  List<int> _generateKickPcm(double volume, int sampleRate) {
    const baseFr = 150.0;
    const targetFr = 60.0;
    const durationMs = 100;
    final durationSamples = (sampleRate * durationMs / 1000).toInt();

    final buffer = <int>[];
    for (int i = 0; i < durationSamples; i++) {
      final t = i / sampleRate;
      final progress = i / durationSamples;
      // Pitch slide from base to target.
      final freq = baseFr + (targetFr - baseFr) * progress;
      // Quick attack, exponential decay envelope.
      final envelope = pow(1.0 - progress, 2.0) as double;
      final sample = (sin(2 * pi * freq * t) * envelope * volume * 127)
          .toInt()
          .clamp(0, 255);
      buffer.add(sample);
    }

    return buffer;
  }

  /// Generate a snare drum sound (noise burst with envelope, ~150ms).
  List<int> _generateSnarePcm(double volume, int sampleRate) {
    const durationMs = 150;
    final durationSamples = (sampleRate * durationMs / 1000).toInt();

    final buffer = <int>[];
    final rng = Random();
    for (int i = 0; i < durationSamples; i++) {
      // Generate random noise (0-255).
      final noise = rng.nextInt(256);
      // Quick attack, exponential decay envelope.
      final progress = i / durationSamples;
      final envelope = pow(1.0 - progress, 1.5) as double;
      final sample = (noise * envelope * volume).toInt().clamp(0, 255);
      buffer.add(sample);
    }

    return buffer;
  }
}
