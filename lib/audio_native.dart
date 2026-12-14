import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'music.dart';

class GameAudio {
  MusicTrack _track = MusicTrack.village;
  MusicTrack? _loaded;
  Future<void> _changes = Future<void>.value();
  final _music = AudioPlayer();
  final _effects = {
    for (final name in ['merge', 'chime', 'celebrate']) name: AudioPlayer(),
  };
  bool _enabled = false, _foreground = true, _disposed = false;

  void setForeground(bool active) {
    _foreground = active;
    if (!active) stopEffects();
    _queueMusic();
  }

  void resumeBattle() {
    _foreground = true;
    _changes = _changes.then((_) => _syncMusic(restart: true));
  }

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

  void setTrack(MusicTrack track) {
    if (_track == track) return;
    _track = track;
    _queueMusic();
  }

  void setMusic(bool enabled) {
    _enabled = enabled;
    _queueMusic();
  }

  void _queueMusic() {
    _changes = _changes.then((_) => _syncMusic());
  }

  Future<void> _syncMusic({bool restart = false}) async {
    if (_disposed) return;
    try {
      if (!_enabled || !_foreground) {
        if (_music.state == PlayerState.playing) await _music.pause();
        return;
      }
      final track = _track;
      if (restart && _music.state == PlayerState.playing) {
        await _music.pause();
      }
      if (track != _loaded) {
        if (_loaded != null) await _music.stop();
        _loaded = null;
        if (_disposed) return;
        await _music.setReleaseMode(ReleaseMode.loop);
        await _music.setVolume(.46);
        await _music.setSource(AssetSource('audio/${track.file}'));
        _loaded = track;
      }
      if (_enabled && _foreground && !_disposed && track == _track &&
          _music.state != PlayerState.playing) {
        await _music.resume();
      }
    } catch (e) {
      debugPrint('Music: $e');
    }
  }

  void play(String name) => unawaited(_play(name));

  Future<void> _play(String name) async {
    if (_disposed || !_foreground) return;
    final player = _effects[name]!;
    try {
      if (player.state == PlayerState.playing) await player.stop();
      if (_disposed || !_foreground) return;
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
