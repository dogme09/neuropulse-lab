import 'dart:async';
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
/// real recorded CC0 sound effects. Uses one dedicated [AudioPlayer] per
/// [SoundCue] so Android SoundPool low-latency mode never collides or swaps
/// cached sound IDs between different cues. Safe in headless unit/widget tests.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool _enabled = true;
  double _masterVolume = 1.0;
  int _generation = 0;

  final Map<SoundCue, AudioPlayer> _players = {};
  final Map<SoundCue, Future<AudioPlayer?>> _pendingPlayers = {};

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
      for (final p in List<AudioPlayer>.of(_players.values)) {
        unawaited(p.stop().catchError((_) {}));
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

  Future<AudioPlayer?> _playerForCue(SoundCue cue) {
    final existing = _players[cue];
    if (existing != null) return Future.value(existing);
    final pending = _pendingPlayers[cue];
    if (pending != null) return pending;

    final gen = _generation;
    late final Future<AudioPlayer?> initFuture;
    initFuture = () async {
      AudioPlayer? player;
      try {
        player = AudioPlayer();
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setPlayerMode(
          kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
        );
        if (gen != _generation) {
          await player.dispose().catchError((_) {});
          return null;
        }
        _players[cue] = player;
        return player;
      } catch (_) {
        if (player != null) {
          await player.dispose().catchError((_) {});
        }
        return null;
      } finally {
        if (_pendingPlayers[cue] == initFuture) {
          _pendingPlayers.remove(cue);
        }
      }
    }();
    _pendingPlayers[cue] = initFuture;
    return initFuture;
  }

  /// Plays a real bundled CC0 audio file if sound effects are enabled.
  Future<void> play(SoundCue cue) async {
    if (!_enabled) return;
    lastPlayedCue = cue;
    if (_isTestEnvironment) return;

    try {
      final player = await _playerForCue(cue);
      if (player == null || !_enabled) return;
      await player.stop();
      await player
          .setVolume((cue.defaultVolume * _masterVolume).clamp(0.0, 1.0));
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
    _generation++;
    final snapshot = List<AudioPlayer>.of(_players.values);
    _players.clear();
    _pendingPlayers.clear();
    for (final p in snapshot) {
      try {
        await p.dispose();
      } catch (_) {}
    }
  }
}
