import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'music.dart';

@JS('navigator.audioSession')
external _AudioSession? get _audioSession;

extension type _AudioSession(JSObject _) implements JSObject {
  external set type(String value);
}

class GameAudio {
  static const _gestures = ['pointerdown', 'pointerup', 'touchend', 'click', 'keydown'];
  MusicTrack _track = MusicTrack.village;
  MusicTrack? _playing;
  web.GainNode? _musicGain;
  Set<String> get _names => {
    'merge.wav', 'chime.wav', 'celebrate.wav', MusicTrack.village.file,
    _track.file, if (_enabled && _track.next != null) _track.next!.file,
  };
  final _buffers = <String, web.AudioBuffer>{};
  final _loading = <String>{};
  final _effects = <String, web.AudioBufferSourceNode>{};
  late final JSFunction _gesture = ((web.Event _) => _activate()).toJS;
  web.AudioContext? _context;
  web.AudioBufferSourceNode? _music;
  bool _enabled = false, _activated = false, _disposed = false;

  GameAudio() {
    // Capture gestures before Flutter dispatches them, including on pushed routes.
    for (final event in _gestures) {
      web.window.addEventListener(event, _gesture, true.toJS);
    }
    _prepare();
  }

  void _prepare() {
    try {
      final context = _context ??= web.AudioContext(
        web.AudioContextOptions(latencyHint: 'interactive'.toJS),
      );
      for (final name in _names) {
        if (!_buffers.containsKey(name) && _loading.add(name)) {
          unawaited(_load(context, name));
        }
      }
    } catch (e) {
      debugPrint('Audio setup: $e');
    }
  }

  Future<void> _load(web.AudioContext context, String name) async {
    try {
      final data = await rootBundle.load('assets/audio/$name');
      if (_disposed) return;
      // decodeAudioData takes ownership of the buffer. Keep bundle data intact.
      final bytes = Uint8List.fromList(Uint8List.sublistView(data));
      final buffer = await context.decodeAudioData(bytes.buffer.toJS).toDart;
      if (_disposed) return;
      if (!_names.contains(name)) return;
      _buffers[name] = buffer;
      if (name == _track.file) _syncMusic();
    } catch (e) {
      debugPrint('Audio load $name: $e');
    } finally {
      _loading.remove(name);
    }
  }

  void _activate() {
    if (_disposed) return;
    if (_context == null || !_buffers.containsKey(_track.file) ||
        _names.any((name) => !_buffers.containsKey(name) && !_loading.contains(name))) {
      _prepare();
    }
    final context = _context;
    if (context == null) return;
    // Call resume inside the gesture itself, before awaiting any asset work.
    if (context.state != 'running') unawaited(_resume(context));
    if (!_activated) {
      _activated = true;
      final unlock = context.createBufferSource();
      unlock.buffer = context.createBuffer(1, 1, context.sampleRate);
      unlock.connect(context.destination);
      unlock.start();
    }
    _syncMusic();
  }

  Future<void> _resume(web.AudioContext context) async {
    try {
      await context.resume().toDart;
    } catch (e) {
      debugPrint('Audio resume: $e');
    }
  }

  web.AudioBufferSourceNode _start(web.AudioBuffer buffer, {bool loop = false}) {
    final context = _context!;
    final volume = context.createGain();
    if (loop) {
      _musicGain = volume;
      volume.gain.setValueAtTime(0, context.currentTime);
      volume.gain.linearRampToValueAtTime(.46, context.currentTime + .4);
    } else {
      volume.gain.value = .55;
    }
    volume.connect(context.destination);
    final source = context.createBufferSource();
    source.buffer = buffer;
    source.loop = loop;
    source.connect(volume);
    source.start();
    return source;
  }

  void setTrack(MusicTrack track) {
    if (_disposed || _track == track) return;
    _track = track;
    final keep = _names;
    _buffers.removeWhere((name, _) => !keep.contains(name));
    if (_enabled) _prepare();
    _syncMusic();
  }

  void setMusic(bool enabled) {
    _enabled = enabled;
    if (enabled) _prepare();
    final context = _context;
    if (enabled && _activated && context != null && context.state != 'running') {
      unawaited(_resume(context));
    }
    _syncMusic();
  }

  void _setSession(String type) {
    try {
      _audioSession?.type = type;
    } catch (e) {
      debugPrint('Audio session: $e');
    }
  }

  void _syncMusic() {
    if (!_enabled) {
      if (_music == null) return;
      _music?.stop();
      _setSession('auto');
      _music = null;
      _playing = null;
      _musicGain = null;
      return;
    }
    final buffer = _buffers[_track.file];
    if (!_activated || buffer == null || _playing == _track) return;
    final old = _music;
    if (old != null) {
      final now = _context!.currentTime;
      final gain = _musicGain!.gain;
      final level = gain.value;
      gain.cancelScheduledValues(now);
      gain.setValueAtTime(level, now);
      gain.linearRampToValueAtTime(0, now + .4);
      old.stop(now + .4);
    } else {
      _setSession('playback');
    }
    _music = _start(buffer, loop: true);
    _playing = _track;
  }

  void play(String name) {
    final buffer = _buffers['$name.wav'];
    if (buffer == null || _disposed) return;
    _effects.remove(name)?.stop();
    _effects[name] = _start(buffer);
  }

  void stopEffects() {
    for (final source in _effects.values) {
      source.stop();
    }
    _effects.clear();
  }

  void dispose() {
    _disposed = true;
    for (final event in _gestures) {
      web.window.removeEventListener(event, _gesture, true.toJS);
    }
    if (_music != null) _setSession('auto');
    _context?.close();
    _buffers.clear();
    _effects.clear();
  }
}
