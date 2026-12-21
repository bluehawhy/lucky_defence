import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ads.dart';

import 'audio_native.dart' if (dart.library.js_interop) 'audio_web.dart';
import 'combat.dart';
import 'music.dart';

part 'units.dart';
part 'lore.dart';
part 'summon_guide.dart';
part 'pixel.dart';
part 'ranked_sprite.dart';
part 'screens.dart';
part 'privacy.dart';
part 'login.dart';
part 'rankings.dart';
part 'battle.dart';
part 'field.dart';
part 'formation.dart';

const allowGuest = !kIsWeb ||
    bool.fromEnvironment('WEB_GUEST_MODE', defaultValue: true);
const bg = Color(0xff100e29);
const panel = Color(0xff251d38);
const cream = Color(0xffffedce);
const amber = Color(0xffffce69);
const cyan = Color(0xff44e3e2);
const red = Color(0xffff6967);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Match the Android 15+ default on older Android versions as well. Do not
  // set legacy status/navigation bar colors or opt out in native themes.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  }
  runApp(const LuckyDefenseApp());
}

class LuckyDefenseApp extends StatefulWidget {
  const LuckyDefenseApp({super.key});

  @override
  State<LuckyDefenseApp> createState() => _LuckyDefenseAppState();
}

class _LuckyDefenseAppState extends State<LuckyDefenseApp> {
  bool _lobbyReady = false;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '운명 방어대',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'DoHyeon', brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(seedColor: amber, brightness: Brightness.dark),
      scaffoldBackgroundColor: bg,
    ),
    home: SkyHome(onLobbyReady: () {
      if (mounted && adMobEnabled && !_lobbyReady) {
        setState(() => _lobbyReady = true);
      }
    }),
    builder: (context, child) => adMobEnabled
      ? SafeArea(top: false, left: false, right: false, child: Column(children: [
          Expanded(child: child ?? const SizedBox.shrink()),
          if (_lobbyReady)
            const SafeArea(top: false, bottom: false, child: AdMobBanner()),
        ]))
      : child ?? const SizedBox.shrink(),
  );
}

String clock(double t) => '${(t ~/ 60).toString().padLeft(2, '0')}:${(t.toInt() % 60).toString().padLeft(2, '0')}';

class GameData extends ChangeNotifier {
  static const maxEnergy = 10;
  static const energyRecovery = Duration(minutes: 10);

  SharedPreferences? prefs;
  final audio = GameAudio();
  Object? _battleOwner;
  Object? _revokedBattleOwner;

  void battleMusic(Object owner, int wave) {
    _battleOwner = owner;
    audio.setTrack(MusicTrack.forWave(wave));
  }

  void leaveBattle(Object owner) {
    // A retry mounts the new route before disposing the previous one.
    if (_battleOwner != owner || disposed) return;
    _battleOwner = null;
    if (_revokedBattleOwner == owner) _revokedBattleOwner = null;
    audio.setTrack(MusicTrack.village);
    // Keep the whole run on the profile that spent the energy.
    scheduleMicrotask(_applyProfile);
  }

  Timer? _energyTimer;
  bool music = true, sound = true, vibration = true, english = false;
  bool disposed = false;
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
      english = p.getBool('english') ?? false;
    } catch (e) { debugPrint('Preferences: $e'); }
    if (kIsWeb && !disposed) audio.setMusic(music);
  }

  late final session = _EmailSession(this);
  String _profile = '';
  String? _nickname;
  String get nickname => _nickname ?? t('수호대장', 'Captain');

  bool get _ownsProfile => session.linked && _profile == 'ld.${session.id}.';

  // Keep background score uploads and explicit edits in order on this device.
  Future<void> _profileQueue = Future<void>.value();

  Future<void> syncProfile({String? newName}) => _accountRequest(newName: newName);

  Future<void> _accountRequest({String? newName, bool start = false}) {
    final owner = _profile;
    final token = session._device;
    bool current() => !disposed && !session._deleting && _ownsProfile && _profile == owner && token == session._device;
    final request = _profileQueue.then<void>((_) async {
      if (!current()) throw StateError('Account changed');
      // The server accepts this local balance only on the very first sync.
      refreshEnergy(notify: false);
      final elapsed = DateTime.now().millisecondsSinceEpoch - _energyUpdatedAt;
      final data = await session._post(start ? 'battle-start' : 'profile', {
        'legacyEnergy': energy,
        'legacyElapsedSeconds': (elapsed ~/ 1000).clamp(0, energyRecovery.inSeconds - 1),
        if (!start) ...{
          'wave': bestWave,
          'seconds': seconds,
          if (newName != null) 'nickname': newName,
          if (newName == null && _nickname != null) 'legacyNickname': _nickname!,
        },
      });
      if (!current()) throw StateError('Account changed');
      final remoteName = data['nickname'] as String?;
      final balance = data['energy'] as int;
      final elapsedSeconds = data['energyElapsedSeconds'] as int;
      final energyChanged = balance != energy;
      energy = balance;
      _energyUpdatedAt = DateTime.now().millisecondsSinceEpoch - elapsedSeconds * 1000;
      prefs?.setInt('${owner}energy', energy);
      prefs?.setInt('${owner}energyUpdatedAt', _energyUpdatedAt);
      final renamed = _nickname != remoteName;
      if (renamed) {
        _nickname = remoteName;
        if (remoteName == null) {
          prefs?.remove('${owner}nickname');
        } else {
          prefs?.setString('${owner}nickname', remoteName);
        }
      }
      final improved = !start && _keepBest(data['wave'] as int, data['seconds'] as int);
      if (renamed || improved || energyChanged || start) notifyListeners();
      if (start && data['started'] != true) throw _noEnergy;
    });
    // A failed upload keeps its local record for the next sync. Interactive
    // callers await the original request and can report errors or retry.
    _profileQueue = request.catchError((Object _) {});
    return request;
  }

  bool _keepBest(int wave, int time) {
    if (wave < bestWave || (wave == bestWave && time <= seconds)) return false;
    bestWave = wave;
    seconds = time;
    prefs?.setInt('${_profile}wave', bestWave);
    prefs?.setInt('${_profile}seconds', seconds);
    return true;
  }

  void _invalidateAccount() {
    if (disposed) return;
    // Stop a run started with the invalidated account; never transfer its
    // scores, experience or energy into the guest profile.
    if (_battleOwner != null && _profile != 'ld.guest.') {
      _revokedBattleOwner = _battleOwner;
    }
    _applyProfile(force: true);
  }

  void _syncInBackground() {
    if (_ownsProfile && !session._deleting) {
      unawaited(syncProfile().catchError((Object _) {}));
    }
  }

  void _applyProfile({bool force = false}) {
    if (disposed) return;
    if (_battleOwner != null && !force) {
      notifyListeners();
      return;
    }
    final id = session.id;
    final next = id == null ? 'ld.guest.' : 'ld.$id.';
    if (_profile == next) return;
    _profile = next;
    final p = prefs;
    if (id != null && !session.review && p != null && !p.containsKey('ld.owner')) {
      // The first account on this device can inherit an unclaimed guest save.
      if (!p.containsKey('wave') && !p.containsKey('experience') &&
          !p.getKeys().any((k) => k.startsWith(next))) {
        for (final key in ['lastGold', 'wave', 'seconds', 'experience', 'energy', 'energyUpdatedAt']) {
          final value = p.getInt('ld.guest.$key');
          if (value != null) p.setInt('$next$key', value);
        }
        final name = p.getString('ld.guest.nickname');
        if (name != null) p.setString('${next}nickname', name);
      }
      p.setInt('ld.owner', id);
    }
    _loadProgress((key) => p?.getInt('$next$key') ??
        (id != null && !session.review && p?.getInt('ld.owner') == id ? p?.getInt(key) : null));
    _syncInBackground();
  }

  void _loadProgress(int? Function(String) read) {
    _energyTimer?.cancel();
    _nickname = prefs?.getString('${_profile}nickname');
    gold = read('lastGold') ?? 120;
    bestWave = read('wave') ?? 0;
    seconds = read('seconds') ?? 0;
    experience = read('experience') ?? bestWave;
    energy = read('energy') ?? maxEnergy;
    _energyUpdatedAt = read('energyUpdatedAt') ?? DateTime.now().millisecondsSinceEpoch;
    if (disposed) return;
    refreshEnergy(notify: false);
    _energyTimer = Timer.periodic(const Duration(minutes: 1), (_) => refreshEnergy());
    notifyListeners();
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
    if (_revokedBattleOwner != null) return;
    gold = coins;
    prefs?.setInt('${_profile}lastGold',coins);
    if (_keepBest(wave, time.toInt())) _syncInBackground();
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
    if (_revokedBattleOwner != null) return;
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

  String get _noEnergy => t('행동력이 부족합니다. 10분마다 1개가 회복됩니다.',
      'Not enough energy. One recovers every 10 minutes.');

  Future<void> useEnergy() async {
    if (_ownsProfile) {
      await _accountRequest(start: true);
      return;
    }
    if (session.linked || _profile != 'ld.guest.') {
      throw t('계정이 변경됐어요. 메인에서 다시 시작해 주세요.',
          'Account changed. Start again from the lobby.');
    }
    refreshEnergy(notify: false);
    if (energy <= 0) throw _noEnergy;
    energy--;
    prefs?.setInt('${_profile}energy', energy);
    prefs?.setInt('${_profile}energyUpdatedAt', _energyUpdatedAt);
    notifyListeners();
  }

  void setting(String key, bool value) {
    switch (key) {
      case 'music':
        music = value;
        audio.setMusic(music);
      case 'sound':
        sound = value;
        if (!sound) audio.stopEffects();
      case 'vibration': vibration = value;
      case 'english': english = value;
      default: return;
    }
    prefs?.setBool(key, value);
    notifyListeners();
  }

  void setForeground(bool active) {
    if (disposed) return;
    audio.setForeground(active);
    session.setForeground(active);
    if (active && _battleOwner == null) _syncInBackground();
  }

  void tap({bool merge = false, bool celebrate = false}) {
    if (sound && !disposed) {
      audio.play(merge ? 'merge' : 'chime');
      if (celebrate) audio.play('celebrate');
    }
    if (vibration) HapticFeedback.selectionClick();
  }

  @override
  void dispose() {
    disposed = true;
    session.dispose();
    _energyTimer?.cancel();
    for (final image in _images.values) { image.dispose(); }
    audio.dispose();
    super.dispose();
  }
}
