import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Real CC0 1.0 recorded sound cues bundled in `assets/audio/`.
/// Zero procedural / code-generated audio.
enum SoundCue {
  click('audio/sfx_click.mp3', 0.45),
  correct('audio/sfx_correct.mp3', 0.72),
  wrong('audio/sfx_wrong.mp3', 0.65),
  fever('audio/sfx_fever.mp3', 0.75),
  coin('audio/sfx_coin.mp3', 0.70),
  victory('audio/sfx_victory.mp3', 0.78),
  lifeline('audio/sfx_lifeline.mp3', 0.68),
  alarm('audio/sfx_alarm.mp3', 0.65);

  /// Relative path under `assets/` expected by [AssetSource].
  final String assetPath;
  final double defaultVolume;

  const SoundCue(this.assetPath, this.defaultVolume);
}

/// Cross-platform (Android + Web) audio playback service for NeuroPulse Lab's
/// real recorded CC0 sound effects. Safe in headless unit/widget tests.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool _enabled = true;
  double _masterVolume = 1.0;
  final List<AudioPlayer> _pool = [];
  Future<void>? _poolInitFuture;
  int _nextIdx = 0;

  /// Exposed for unit/widget tests to verify real audio cues trigger cleanly.
  SoundCue? lastPlayedCue;

  bool get enabled => _enabled;
  double get volume => _masterVolume;

  void setVolume(double value) {
    _masterVolume = value.clamp(0.0, 1.0);
  }

  void setEnabled(bool value) {
    _enabled = value;
    if (!value) {
      for (final p in _pool) {
        try {
          p.stop();
        } catch (_) {}
      }
    }
  }

  bool get _isTestEnvironment {
    try {
      return ServicesBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  Future<void> _ensurePoolInitialized() {
    if (_pool.isNotEmpty) return Future.value();
    return _poolInitFuture ??= () async {
      final created = <AudioPlayer>[];
      try {
        for (int i = 0; i < 3; i++) {
          final p = AudioPlayer();
          await p.setReleaseMode(ReleaseMode.stop);
          created.add(p);
        }
        _pool.addAll(created);
      } catch (_) {
        for (final p in created) {
          try {
            await p.dispose();
          } catch (_) {}
        }
        rethrow;
      } finally {
        _poolInitFuture = null;
      }
    }();
  }

  /// Plays a real bundled CC0 audio file if sound effects are enabled.
  Future<void> play(SoundCue cue) async {
    if (!_enabled) return;
    lastPlayedCue = cue;
    if (_isTestEnvironment) return;

    try {
      await _ensurePoolInitialized();
      if (_pool.isEmpty || !_enabled) return;
      final player = _pool[_nextIdx % _pool.length];
      _nextIdx++;
      await player.stop();
      await player.setVolume((cue.defaultVolume * _masterVolume).clamp(0.0, 1.0));
      await player.play(
        AssetSource(cue.assetPath),
        mode: kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
      );
    } on MissingPluginException {
      // Headless widget tests have no native audio channel; ignore cleanly.
    } catch (_) {
      // Never block clinical gameplay if browser autoplay policy defers audio.
    }
  }

  void playClick() => play(SoundCue.click);
  void playCorrect({bool fever = false}) =>
      play(fever ? SoundCue.fever : SoundCue.correct);
  void playWrong() => play(SoundCue.wrong);
  void playCoin() => play(SoundCue.coin);
  void playVictory() => play(SoundCue.victory);
  void playLifeline() => play(SoundCue.lifeline);
  void playAlarm() => play(SoundCue.alarm);

  Future<void> dispose() async {
    final snapshot = List<AudioPlayer>.of(_pool);
    _pool.clear();
    _poolInitFuture = null;
    for (final p in snapshot) {
      try {
        await p.dispose();
      } catch (_) {}
    }
  }
}
