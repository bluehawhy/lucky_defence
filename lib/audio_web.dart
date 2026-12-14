import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'music.dart';

@JS('navigator.audioSession')
external _AudioSession? get _audioSession;

extension type _AudioSession(JSObject _) implements JSObject {
  external String get type;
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
  late final JSFunction _visibility = ((web.Event event) {
    setForeground(event.type != 'pagehide' && !web.document.hidden);
  }).toJS;
  web.AudioContext? _context;
  String? _previousSessionType;
  web.AudioBufferSourceNode? _music;
  bool _enabled = false, _activated = false, _disposed = false;
  bool _foreground = !web.document.hidden;
  bool _unlockNeeded = true;
  Timer? _recovery;
  final _clockCheck = Stopwatch();
  double? _lastAudioTime;
  double _startedAt = 0, _offset = 0;
  MusicTrack? _pausedTrack;

  GameAudio() {
    // Capture gestures before Flutter dispatches them, including on pushed routes.
    for (final event in _gestures) {
      web.window.addEventListener(event, _gesture, true.toJS);
    }
    web.document.addEventListener('visibilitychange', _visibility);
    web.window.addEventListener('pagehide', _visibility);
    web.window.addEventListener('pageshow', _visibility);
    _prepare();
  }

  void setForeground(bool active) {
    if (_disposed) return;
    _recovery?.cancel();
    _foreground = active && !web.document.hidden;
    if (!_foreground) {
      _unlockNeeded = true;
      _lastAudioTime = null;
      _stopMusic();
      stopEffects();
      return;
    }
    _prepare();
    final context = _context;
    if (!_activated || context == null || context.state == 'closed') return;
    if (context.state != 'running') unawaited(_resume(context));
    _checkClock(context);
    _syncMusic();
    _recovery = Timer(const Duration(milliseconds: 450), () {
      if (_context != context || !_foreground || !_checkClock(context)) return;
      _unlockNeeded = true;
      unawaited(_restartClock(context));
    });
  }

  Future<void> _restartClock(web.AudioContext context) async {
    try {
      if (context.state == 'running') await context.suspend().toDart;
      if (!_disposed && _foreground && context == _context) await _resume(context);
    } catch (e) {
      debugPrint('Audio recovery: $e');
    }
  }

  void resumeBattle() {
    if (_disposed || web.document.hidden) return;
    // Reconnect the loop at its current position even if the browser kept
    // reporting the old source as active throughout the interruption.
    _stopMusic();
    _activate();
    setForeground(true);
  }

  // After an interruption a browser can report "running" with a frozen clock.
  bool _checkClock(web.AudioContext context) {
    if (_lastAudioTime != context.currentTime) {
      _lastAudioTime = context.currentTime;
      _clockCheck..reset()..start();
      return false;
    }
    return _clockCheck.elapsedMilliseconds > 350;
  }

  void _retireContext(web.AudioContext context) {
    _stopMusic();
    stopEffects();
    _context = null;
    _lastAudioTime = null;
    _unlockNeeded = true;
    if (context.state != 'closed') context.close();
  }

  void _prepare() {
    _useAmbientSession();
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
    if (_disposed || web.document.hidden) return;
    // A visible tap also recovers from a missing Flutter resumed event.
    _foreground = true;
    final previous = _context;
    if (previous != null && (previous.state == 'closed' ||
        (_activated && (_checkClock(previous) ||
            (_unlockNeeded && previous.state != 'running'))))) {
      // Recreate inside the user gesture and reuse the decoded music and SFX.
      _retireContext(previous);
    }
    if (_context == null || !_buffers.containsKey(_track.file) ||
        _names.any((name) => !_buffers.containsKey(name) && !_loading.contains(name))) {
      _prepare();
    }
    final context = _context;
    if (context == null) return;
    if (_unlockNeeded) _useAmbientSession();
    // Call resume inside the gesture itself, before awaiting any asset work.
    if (context.state != 'running') unawaited(_resume(context));
    if (_unlockNeeded) {
      _activated = true;
      _unlockNeeded = false;
      _checkClock(context);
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
      if (!_disposed && _foreground && _context == context) _syncMusic();
    } catch (e) {
      if (_context == context) _unlockNeeded = true;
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
    if (loop) {
      final offset = _pausedTrack == _track ? _offset % buffer.duration : 0.0;
      _startedAt = context.currentTime - offset;
      _pausedTrack = null;
      source.start(0, offset);
    } else {
      source.start();
    }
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
    if (!_foreground || _disposed) return;
    if (enabled) _prepare();
    final context = _context;
    if (enabled && _activated && context != null && context.state != 'running') {
      unawaited(_resume(context));
    }
    _syncMusic();
  }

  // Music and effects share one session. Keep it mixable even when the
  // music is paused, muted, or reconnected after a browser interruption.
  void _useAmbientSession() {
    try {
      final session = _audioSession;
      if (session == null || session.type == 'ambient') return;
      _previousSessionType ??= session.type;
      session.type = 'ambient';
    } catch (e) {
      debugPrint('Audio session: $e');
    }
  }

  void _stopMusic() {
    final source = _music;
    if (source == null) return;
    _pausedTrack = _playing;
    _offset = _context!.currentTime - _startedAt;
    source.stop();
    _music = null;
    _playing = null;
    _musicGain = null;
  }

  void _syncMusic() {
    if (_disposed || !_foreground || _context?.state == 'closed') return;
    if (!_enabled) {
      _stopMusic();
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
    }
    _music = _start(buffer, loop: true);
    _playing = _track;
  }

  void play(String name) {
    final buffer = _buffers['$name.wav'];
    if (buffer == null || _disposed || !_foreground) return;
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
    _recovery?.cancel();
    web.document.removeEventListener('visibilitychange', _visibility);
    web.window.removeEventListener('pagehide', _visibility);
    web.window.removeEventListener('pageshow', _visibility);
    for (final event in _gestures) {
      web.window.removeEventListener(event, _gesture, true.toJS);
    }
    _context?.close();
    try {
      final previous = _previousSessionType;
      final session = _audioSession;
      if (previous != null && session != null && session.type == 'ambient') {
        session.type = previous;
      }
    } catch (e) {
      debugPrint('Audio session restore: $e');
    }
    _buffers.clear();
    _effects.clear();
  }
}
