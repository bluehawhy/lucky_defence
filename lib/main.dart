import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'units.dart';
part 'pixel.dart';
part 'screens.dart';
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
  SharedPreferences? prefs;
  final musicPlayer = AudioPlayer();
  final effects = AudioPlayer();
  bool music = true, sound = true, vibration = true, high = true, english = false;
  bool started = false, disposed = false;
  int bestWave = 0, seconds = 0, gold = 120;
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
      gold = p.getInt('lastGold') ?? 120;
      bestWave = p.getInt('wave') ?? 0;
      seconds = p.getInt('seconds') ?? 0;
    } catch (e) { debugPrint('Preferences: $e'); }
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
    prefs?.setInt('lastGold',coins);
    if (wave > bestWave || (wave == bestWave && time.toInt() > seconds)) {
      bestWave = wave;
      seconds = time.toInt();
      prefs?.setInt('wave', bestWave);
      prefs?.setInt('seconds', seconds);
    }
    notifyListeners();
  }

  void setting(String key, bool value) {
    switch (key) {
      case 'music': music = value; syncMusic();
      case 'sound': sound = value;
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

  Future<void> tap({bool merge = false}) async {
    if (vibration) HapticFeedback.selectionClick();
    if (sound) {
      try { await effects.play(AssetSource(merge ? 'audio/merge.wav' : 'audio/chime.wav'), volume: .55); }
      catch (e) { debugPrint('SFX: $e'); }
    }
  }

  @override
  void dispose() {
    disposed = true;
    for (final image in _images.values) { image.dispose(); }
    effects.dispose();
    musicPlayer.dispose();
    super.dispose();
  }
}
