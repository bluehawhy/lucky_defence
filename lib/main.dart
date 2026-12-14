import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'combat.dart';

part 'units.dart';
part 'pixel.dart';
part 'screens.dart';
part 'login.dart';
part 'battle.dart';
part 'field.dart';

const bg = Color(0xff100e29);
const panel = Color(0xff251d38);
const cream = Color(0xffffedce);
const amber = Color(0xffffce69);
const cyan = Color(0xff44e3e2);
const red = Color(0xffff6967);

void main() => runApp(const LuckyDefenseApp());

class LuckyDefenseApp extends StatelessWidget {
  const LuckyDefenseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '운명 방어대',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'DoHyeon', brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: amber, brightness: Brightness.dark),
      scaffoldBackgroundColor: bg,
    ),
    home: const SkyHome(),
  );
}

String clock(double t) => '${(t ~/ 60).toString().padLeft(2, '0')}:${(t.toInt() % 60).toString().padLeft(2, '0')}';

class GameData extends ChangeNotifier {
  static const maxEnergy = 10;
  static const energyRecovery = Duration(minutes: 10);

  SharedPreferences? prefs;
  final musicPlayer = AudioPlayer();
  final effects = AudioPlayer();
  final _mergePlayer = AudioPlayer();
  final _celebrationPlayer = AudioPlayer();
  Timer? _energyTimer;
  bool music = true, sound = true, vibration = true, high = true, english = false;
  bool started = false, disposed = false;
  int bestWave = 0, seconds = 0, gold = 120, experience = 0, energy = maxEnergy;
  int _energyUpdatedAt = 0;
  late ui.Image atlas, board, cast;
  final _images = <String, ui.Image>{};

  static String _spritePath(String id) => 'sprites/characters/$id.webp';

  ui.Image character(String id) => _images[_spritePath(id)]!;

  Future<void> loadCharacters(ValueChanged<double> progress) async {
    final ids = [
      for (final unit in allyPool) unit.spriteId,
      for (final hero in heroes) hero.spriteId,
    ];
    const batchSize = 6;
    for (var start = 0; start < ids.length; start += batchSize) {
      if (disposed) return;
      final end = math.min(start + batchSize, ids.length);
      await Future.wait([
        for (var i = start; i < end; i++) load(_spritePath(ids[i])),
      ]);
      progress(end / ids.length);
    }
  }

  String t(String ko, String en) => english ? en : ko;
  Future<void> restore() async {
    try {
      final p = await SharedPreferences.getInstance();
      prefs = p;
      music = p.getBool('music') ?? true;
      sound = p.getBool('sound') ?? true;
      vibration = p.getBool('vibration') ?? true;
      high = p.getBool('high') ?? true;
      english = p.getBool('english') ?? false;
    } catch (e) { debugPrint('Preferences: $e'); }
  }

  String _profile = '';
  Future<void> selectProfile(int id) async {
    final p = await SharedPreferences.getInstance();
    prefs = p;
    _energyTimer?.cancel();
    _profile = 'ld.$id.';
    // Keep existing local progress for the first account on this device.
    if (!p.containsKey('ld.owner')) await p.setInt('ld.owner', id);
    int? read(String key) => p.getInt('$_profile$key') ??
        (p.getInt('ld.owner') == id ? p.getInt(key) : null);
    gold = read('lastGold') ?? 120;
    bestWave = read('wave') ?? 0;
    seconds = read('seconds') ?? 0;
    experience = read('experience') ?? bestWave;
    energy = read('energy') ?? maxEnergy;
    _energyUpdatedAt = read('energyUpdatedAt') ?? DateTime.now().millisecondsSinceEpoch;
    if (disposed) return;
    refreshEnergy(notify: false);
    _energyTimer = Timer.periodic(const Duration(minutes: 1), (_) => refreshEnergy());
  }

  Future<ui.Image> load(String path) async {
    final cached = _images[path];
    if (cached != null) return cached;
    final data = await rootBundle.load('assets/$path');
    final codec = await ui.instantiateImageCodec(Uint8List.sublistView(data));
    try {
      final result = (await codec.getNextFrame()).image;
      if (disposed) { result.dispose(); throw StateError('Closed'); }
      _images[path] = result;
      return result;
    } finally { codec.dispose(); }
  }

  void saveBattle(int wave, double time, int coins) {
    gold = coins;
    prefs?.setInt('${_profile}lastGold',coins);
    if (wave > bestWave || (wave == bestWave && time.toInt() > seconds)) {
      bestWave = wave;
      seconds = time.toInt();
      prefs?.setInt('${_profile}wave', bestWave);
      prefs?.setInt('${_profile}seconds', seconds);
    }
    notifyListeners();
  }

  int xpAtLevel(int level) => 5 * level * (level - 1);

  int get level {
    var value = 1;
    while (experience >= xpAtLevel(value + 1)) {
      value++;
    }
    return value;
  }

  int get levelProgress => experience - xpAtLevel(level);
  int get levelProgressMax => 10 * level;
  double get levelProgressRatio => levelProgress / levelProgressMax;

  void completeWave(int wave) {
    experience += wave;
    prefs?.setInt('${_profile}experience', experience);
    notifyListeners();
  }

  void refreshEnergy({bool notify = true}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (energy >= maxEnergy) {
      _energyUpdatedAt = now;
      prefs?.setInt('${_profile}energyUpdatedAt', _energyUpdatedAt);
      return;
    }
    final elapsed = now - _energyUpdatedAt;
    final recovered = elapsed ~/ energyRecovery.inMilliseconds;
    if (recovered <= 0) return;
    energy = math.min(maxEnergy, energy + recovered);
    _energyUpdatedAt = energy == maxEnergy
        ? now
        : _energyUpdatedAt + recovered * energyRecovery.inMilliseconds;
    prefs?.setInt('${_profile}energy', energy);
    prefs?.setInt('${_profile}energyUpdatedAt', _energyUpdatedAt);
    if (notify) notifyListeners();
  }

  bool useEnergy() {
    refreshEnergy(notify: false);
    if (energy <= 0) return false;
    energy--;
    prefs?.setInt('${_profile}energy', energy);
    prefs?.setInt('${_profile}energyUpdatedAt', _energyUpdatedAt);
    notifyListeners();
    return true;
  }

  void setting(String key, bool value) {
    switch (key) {
      case 'music': music = value; syncMusic();
      case 'sound':
        sound = value;
        if (!sound) {
          for (final player in [effects, _mergePlayer, _celebrationPlayer]) {
            unawaited(player.stop());
          }
        }
      case 'vibration': vibration = value;
      case 'english': english = value;
      case 'high': high = value;
      default: return;
    }
    prefs?.setBool(key, value);
    notifyListeners();
  }

  Future<void> syncMusic() async {
    try {
      if (!music || !started) { await musicPlayer.pause(); return; }
      if (musicPlayer.state == PlayerState.playing) return;
      await musicPlayer.setReleaseMode(ReleaseMode.loop);
      if (music && !disposed) await musicPlayer.play(AssetSource('audio/sky.wav'), volume: .36);
    } catch (e) { debugPrint('Music: $e'); }
  }

  void tap({bool merge = false, bool celebrate = false}) {
    if (vibration) HapticFeedback.selectionClick();
    if (!sound || disposed) return;
    if (merge) {
      unawaited(_playEffect(_mergePlayer, 'merge'));
    } else {
      unawaited(_playEffect(effects, 'chime'));
    }
    if (celebrate) unawaited(_playEffect(_celebrationPlayer, 'celebrate'));
  }

  Future<void> _playEffect(AudioPlayer player, String name) async {
    try {
      if (player.state == PlayerState.playing) await player.stop();
      if (sound && !disposed) await player.play(AssetSource('audio/$name.wav'), volume: .55);
    } catch (e) {
      debugPrint('SFX $name: $e');
    }
  }

  @override
  void dispose() {
    disposed = true;
    _energyTimer?.cancel();
    for (final image in _images.values) { image.dispose(); }
    effects.dispose();
    _mergePlayer.dispose();
    _celebrationPlayer.dispose();
    musicPlayer.dispose();
    super.dispose();
  }
}
