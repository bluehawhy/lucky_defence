import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class GameAudio {
  final _music = AudioPlayer();
  final _effects = {
    for (final name in ['merge', 'chime', 'celebrate']) name: AudioPlayer(),
  };
  bool _enabled = false, _disposed = false;

  GameAudio() {
    for (final entry in _effects.entries) {
      unawaited(_prepare(entry.key, entry.value));
    }
  }

  Future<void> _prepare(String name, AudioPlayer player) async {
    try {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(.55);
      await player.setSource(AssetSource('audio/$name.wav'));
    } catch (e) {
      debugPrint('Audio load $name: $e');
    }
  }

  void setMusic(bool enabled) {
    _enabled = enabled;
    unawaited(_syncMusic());
  }

  Future<void> _syncMusic() async {
    try {
      if (!_enabled) {
        await _music.pause();
      } else if (_music.state != PlayerState.playing) {
        await _music.setReleaseMode(ReleaseMode.loop);
        if (_enabled && !_disposed) {
          await _music.play(AssetSource('audio/sky.wav'), volume: .46);
        }
      }
    } catch (e) {
      debugPrint('Music: $e');
    }
  }

  void play(String name) => unawaited(_play(name));

  Future<void> _play(String name) async {
    final player = _effects[name]!;
    try {
      if (player.state == PlayerState.playing) await player.stop();
      if (_disposed) return;
      if (player.source == null) {
        await player.play(AssetSource('audio/$name.wav'), volume: .55);
      } else {
        await player.resume();
      }
    } catch (e) {
      debugPrint('SFX $name: $e');
    }
  }

  void stopEffects() {
    for (final player in _effects.values) {
      unawaited(player.stop());
    }
  }

  void dispose() {
    _disposed = true;
    for (final player in [..._effects.values, _music]) {
      player.dispose();
    }
  }
}
