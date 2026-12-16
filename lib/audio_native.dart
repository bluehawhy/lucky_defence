import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'music.dart';
import 'startup_services.dart';

class GameAudio {
  static Future<bool?>? _platformReady;

  // audioplayers caches its platform initialization Future internally.
  // Share a guarded result so failures never cross players' error zones.
  static Future<bool?> _preparePlatform() =>
      _platformReady ??= optionalSdkCall(() async {
        await AudioPlayer.global.ensureInitialized();
        return true;
      }, (error, _) => debugPrint('Audio platform: ${error.runtimeType}'));

  MusicTrack _track = MusicTrack.village;
  MusicTrack? _loaded;
  final _music = _deferredPlayer('music', ReleaseMode.loop, .46);
  final _effects = {
    for (final name in ['merge', 'chime', 'celebrate'])
      name: _deferredPlayer(name, ReleaseMode.stop, .55),
  };
  final _preparedEffects = <String>{};
  bool _enabled = false, _foreground = true, _disposed = false;
  int _effectGeneration = 0;

  static DeferredAudioPlayer<AudioPlayer> _deferredPlayer(
    String name,
    ReleaseMode mode,
    double volume,
  ) =>
      DeferredAudioPlayer(
        () async {
          if (await _preparePlatform() != true) return null;
          final player = AudioPlayer();
          try {
            // This public call waits for player creation and attaches an error
            // handler before the platform channel can complete.
            await player.setReleaseMode(mode);
            await player.setVolume(volume);
            return player;
          } catch (_) {
            try {
              await player.dispose();
            } catch (_) {
              // Release can also fail if the plugin never created the player.
            }
            rethrow;
          }
        },
        (player) => player.dispose(),
        (error, _) => debugPrint('Audio $name: ${error.runtimeType}'),
      );

  void setForeground(bool active) {
    _foreground = active;
    if (!active) stopEffects();
    _queueMusic();
  }

  void resumeBattle() {
    _foreground = true;
    _queueMusic(restart: true);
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

  bool get _canPlayMusic => _enabled && _foreground && !_disposed;

  void _queueMusic({bool restart = false}) {
    unawaited(
      _music.use((player) async {
        if (!_canPlayMusic) {
          if (player.state == PlayerState.playing) await player.pause();
          return;
        }
        final track = _track;
        if (restart && player.state == PlayerState.playing)
          await player.pause();
        if (track != _loaded) {
          if (_loaded != null) await player.stop();
          _loaded = null;
          if (!_canPlayMusic) return;
          await player.setSource(AssetSource('audio/${track.file}'));
          _loaded = track;
        }
        if (_canPlayMusic &&
            track == _track &&
            player.state != PlayerState.playing) {
          await player.resume();
        }
      }, create: _canPlayMusic),
    );
  }

  void play(String name) {
    final effect = _effects[name];
    if (effect == null || _disposed || !_foreground) return;
    final generation = _effectGeneration;
    bool current() =>
        !_disposed && _foreground && generation == _effectGeneration;
    unawaited(
      effect.use((player) async {
        if (player.state == PlayerState.playing) await player.stop();
        if (!_preparedEffects.contains(name)) {
          if (!current()) return;
          await player.setSource(AssetSource('audio/$name.wav'));
          _preparedEffects.add(name);
        }
        if (current()) await player.resume();
      }, isCurrent: current),
    );
  }

  void stopEffects() {
    _effectGeneration++;
    for (final player in _effects.values) {
      unawaited(player.use((player) => player.stop(), create: false));
    }
  }

  void dispose() {
    _disposed = true;
    _effectGeneration++;
    for (final player in [..._effects.values, _music]) {
      unawaited(player.close());
    }
  }
}
