import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';

void main() => runApp(const LuckyDefenseApp());

const Color bg = Color(0xFF090D12);
const Color panel = Color(0xFF161C22);
const Color steel = Color(0xFF77818A);
const Color cyan = Color(0xFF69D8E7);
const Color amber = Color(0xFFD7B36A);
const Color red = Color(0xFFDC6964);

class LuckyDefenseApp extends StatelessWidget {
  const LuckyDefenseApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '운명 방어대',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(seedColor: cyan, brightness: Brightness.dark),
          fontFamily: 'Roboto',
        ),
        home: const SurvivalScreen(),
      );
}

enum Rank { common, rare, epic, legendary }
extension RankInfo on Rank {
  String get label => switch (this) {
        Rank.common => '일반',
        Rank.rare => '희귀',
        Rank.epic => '정예',
        Rank.legendary => '전설',
      };
  Color get color => switch (this) {
        Rank.common => const Color(0xFFAEB8BD),
        Rank.rare => const Color(0xFF70C9E0),
        Rank.epic => const Color(0xFFB89BDA),
        Rank.legendary => const Color(0xFFD8B66E),
      };
  int get baseDamage => switch (this) {
        Rank.common => 200,
        Rank.rare => 500,
        Rank.epic => 1200,
        Rank.legendary => 2500,
      };
}

enum Faction { frontier, crystal, colony, drifters }
extension FactionInfo on Faction {
  String get label => switch (this) {
        Faction.frontier => '개척단',
        Faction.crystal => '수정회',
        Faction.colony => '균사 군락',
        Faction.drifters => '유랑단',
      };
  int get spriteIndex => switch (this) {
        Faction.frontier => 0,
        Faction.crystal => 1,
        Faction.colony => 2,
        Faction.drifters => 0,
      };
}

enum WeaponGroup {
  frontierRifle, frontierHeavy, frontierAir, colonyClaw, colonySpore,
  colonyWing, crystalGround, crystalAir,
}
extension WeaponInfo on WeaponGroup {
  String get label => switch (this) {
        WeaponGroup.frontierRifle => '개척단 소총',
        WeaponGroup.frontierHeavy => '개척단 중화기',
        WeaponGroup.frontierAir => '개척단 비행 무기',
        WeaponGroup.colonyClaw => '군락 발톱',
        WeaponGroup.colonySpore => '군락 포자포',
        WeaponGroup.colonyWing => '군락 비행 무기',
        WeaponGroup.crystalGround => '수정회 지상 무기',
        WeaponGroup.crystalAir => '수정회 공중 무기',
      };
  bool get costKnown => index == 0 || index == 3 || index == 6 || index == 7;
  int costAt(int level) => 25 + 5 * level;
}

class Hero {
  const Hero(this.name, this.faction, this.ability, {this.attacks = false, this.startMinerals = 0});
  final String name;
  final Faction faction;
  final String ability;
  final bool attacks;
  final int startMinerals;
}

const List<Hero> heroes = [
  Hero('철갑 대장 로크', Faction.frontier, '개척단 보병 무기 공업 적용. 개척 사수 12기 보유 시 미네랄 200', attacks: true),
  Hero('별무리 검객 루나', Faction.crystal, '수정회 기본 공업 4단계'),
  Hero('포자 사제 모아', Faction.colony, '균사 군락 기본 공업 3단계, 시작 미네랄 +30', startMinerals: 30),
  Hero('황무지 지휘관 바론', Faction.frontier, '희귀 출현 확률 감소, 비밀 등급 이상 확률 2배'),
  Hero('고철술사 토토', Faction.drifters, '유랑단 기본 공업 4단계, 시작 미네랄 +10', startMinerals: 10),
  Hero('바위 거인 그론', Faction.colony, '군락 공업 적용. 바위 거인 보유 시 1기 추가', attacks: true),
  Hero('틈새 검객 시프', Faction.drifters, '유랑단 공업 적용. 군락·수정회 조합 효과', attacks: true),
  Hero('수정 방패 아르카', Faction.crystal, '수정회 기본 공업 3단계, 시작 미네랄 +30', startMinerals: 30),
  Hero('개척 장군 베르크', Faction.frontier, '개척단 기본 공업 3단계, 시작 미네랄 +30', startMinerals: 30),
  Hero('잠복 사냥꾼 니아', Faction.colony, '일반·희귀 등장 확률 변경', attacks: true),
  Hero('추적자 키오', Faction.colony, '잠복 사냥꾼 획득 시 미네랄 20'),
  Hero('균열 군주 노바', Faction.drifters, '모든 유닛 기본 공업 2단계, 시작 미네랄 +50', startMinerals: 50),
  Hero('광휘술사 세라', Faction.crystal, '수정 돌격수 획득 시 미네랄 25'),
  Hero('군락 심장 오르크', Faction.colony, '균사 군락 기본 공업 5단계'),
  Hero('포격수 드락', Faction.frontier, '개척단 공업 적용. 포격수 4기 보유 시 2기 추가', attacks: true),
  Hero('기계공 리벳', Faction.frontier, '공격 주기마다 적을 지정해 잠금', attacks: true),
  Hero('안개 여왕 이리스', Faction.crystal, '라운드 시작 시 8% 확률로 그림자 검객 획득'),
  Hero('그림자 추적자 제로', Faction.crystal, '수정회 공업 적용. 그림자 검객 4기 보유 시 2기 추가', attacks: true),
  Hero('포자 여왕 베라', Faction.colony, '포자 속박 자동 사용. 가시 추적자 획득 시 미네랄 15', attacks: true),
  Hero('유랑 상인 핀', Faction.drifters, '등급별 유닛 종류를 모두 모으면 미네랄 70'),
  Hero('철갑 사수 레이', Faction.crystal, '수정 돌격수를 수정 사수로 교체. 수정 사수 12기 보유 시 수정회 공업 +3'),
  Hero('황혼 저격수 케일', Faction.colony, '적 처치 시 7% 확률로 미네랄 보상 3배', attacks: true),
];

class EnemySpec {
  const EnemySpec(this.name, this.hp, this.shield, this.armor, {this.boss = false});
  final String name;
  final int hp, shield, armor;
  final bool boss;
}

const List<EnemySpec> roundSpecs = [
  EnemySpec('먼지 척후병', 10, 100, 0),
  EnemySpec('화염 돌격수', 30, 100, 0),
  EnemySpec('수리 요정', 80, 100, 0),
  EnemySpec('망령 사수', 140, 100, 0),
  EnemySpec('폐허 거수', 1000, 100, 1, boss: true),
  EnemySpec('가시벌레', 230, 100, 1),
  EnemySpec('포자 사수', 260, 100, 1),
  EnemySpec('굴굴이', 300, 100, 1),
  EnemySpec('철갑 멧돼지', 400, 100, 1),
  EnemySpec('군락 수호핵', 3000, 100, 3, boss: true),
  EnemySpec('별무리 검객', 600, 100, 2),
  EnemySpec('수정 창병', 580, 200, 3),
  EnemySpec('공명술사', 800, 300, 3),
  EnemySpec('그림자 칼날', 800, 400, 4),
  EnemySpec('수정 관문', 5000, 3000, 5, boss: true),
  EnemySpec('잔해 질주차', 1000, 100, 5),
  EnemySpec('철갑 보행기', 1500, 100, 6),
  EnemySpec('포격 거인', 1800, 100, 8),
  EnemySpec('톱니 지뢰', 1700, 100, 9),
  EnemySpec('용광로 괴수', 9999, 9999, 10, boss: true),
  EnemySpec('공허 나방', 3000, 100, 10),
  EnemySpec('황혼 맹수', 4000, 100, 15),
  EnemySpec('파편 요정', 1000, 100, 255),
  EnemySpec('열기 먹보', 3800, 100, 16),
  EnemySpec('부유 군락', 100, 30000, 255, boss: true),
  EnemySpec('수송 드론', 3500, 2500, 20),
  EnemySpec('감시등', 4000, 3000, 20),
  EnemySpec('굴착 괴수', 6000, 6000, 24),
  EnemySpec('중력 구슬', 100, 9999, 255),
  EnemySpec('방벽 기사', 100, 65000, 255, boss: true),
  EnemySpec('돌격선', 9999, 9999, 25),
  EnemySpec('유리날개', 10000, 10000, 28),
  EnemySpec('파동 탐지기', 6000, 6000, 255),
  EnemySpec('폭풍 순양함', 15000, 10000, 30),
  EnemySpec('상공 성채', 80000, 30000, 30, boss: true),
  EnemySpec('잔영 꼬마', 16000, 10000, 32),
  EnemySpec('군락 여왕', 16500, 12000, 34),
  EnemySpec('수정 알', 10000, 10000, 255),
  EnemySpec('애벌레 괴물', 20000, 20000, 35),
  EnemySpec('심층 군주', 100000, 40000, 50, boss: true),
  EnemySpec('유성 기수', 25000, 30000, 40),
  EnemySpec('분광 방패', 35000, 20000, 40),
  EnemySpec('공간 비틀이', 30000, 10000, 255),
  EnemySpec('유성 운반체', 40000, 20000, 45),
  EnemySpec('균열문', 200000, 65000, 60, boss: true),
  EnemySpec('바위껍질 파수꾼', 50000, 12000, 50),
  EnemySpec('메마른 사냥꾼', 60000, 20000, 50),
  EnemySpec('눈바위 거수', 65000, 10000, 255),
  EnemySpec('바람깃새', 75000, 30000, 50),
  EnemySpec('고대 침묵자', 600000, 65000, 100, boss: true),
];

class Defender {
  Defender(this.name, this.symbol, this.rank, this.weapon, this.faction, {required this.position});
  final String name, symbol;
  final Rank rank;
  final WeaponGroup weapon;
  final Faction faction;
  Offset position;
  int level = 1;
  double get range => switch (weapon) {
        WeaponGroup.frontierRifle => .38,
        WeaponGroup.frontierHeavy => .43,
        WeaponGroup.frontierAir => .49,
        WeaponGroup.colonyClaw => .25,
        WeaponGroup.colonySpore => .39,
        WeaponGroup.colonyWing => .48,
        WeaponGroup.crystalGround => .32,
        WeaponGroup.crystalAir => .48,
      };
  int get damage => rank.baseDamage + (level - 1) * 80;
}

class Invader {
  Invader(this.spec) : hp = spec.hp.toDouble(), shield = spec.shield.toDouble();
  final EnemySpec spec;
  double hp, shield;
  double progress = 0;
  double get maxHp => spec.hp.toDouble();
  double get maxShield => spec.shield.toDouble();
  double get totalHealth => hp + shield;
  double get maxTotal => maxHp + maxShield;
  bool get boss => spec.boss;
  void initialize() { hp = maxHp; shield = maxShield; }
  void hit(int amount) {
    var damage = math.max(1, amount - spec.armor).toInt();
    if (shield > 0) {
      final absorbed = math.min(shield, damage.toDouble());
      shield -= absorbed;
      damage -= absorbed.toInt();
    }
    if (damage > 0) hp -= damage;
  }
}

const allyPool = <(String, String, WeaponGroup, Faction)>[
  ('개척 사수', '▣', WeaponGroup.frontierRifle, Faction.frontier),
  ('화염 방패병', '♨', WeaponGroup.frontierRifle, Faction.frontier),
  ('수정 돌격수', '⚔', WeaponGroup.crystalGround, Faction.crystal),
  ('수정 사수', '⬢', WeaponGroup.crystalGround, Faction.crystal),
  ('가시 추적자', '◆', WeaponGroup.colonyClaw, Faction.colony),
  ('포자 투척수', '✣', WeaponGroup.colonySpore, Faction.colony),
  ('강철 수호기', '▤', WeaponGroup.frontierHeavy, Faction.frontier),
  ('유영 날개', '✦', WeaponGroup.colonyWing, Faction.colony),
];

class SurvivalScreen extends StatefulWidget {
  const SurvivalScreen({super.key});
  @override
  State<SurvivalScreen> createState() => _SurvivalScreenState();
}

class _SurvivalScreenState extends State<SurvivalScreen> {
  final random = math.Random();
  final defenders = <Defender>[];
  final invaders = <Invader>[];
  final upgradeLevels = List<int>.filled(8, 0);
  final selectedForCombine = <int>{};
  late Hero hero;
  Timer? timer;
  int coins = 120, wave = 1, kills = 0;
  static const int enemyLimit = 100;
  int selectedDefenderIndex = -1;
  Size _arenaSize = Size.zero;
  int spawned = 0, spawnTicks = 0, attackTicks = 0, elapsedTicks = 0;
  double elapsed = 0;
  bool active = true, paused = false, lost = false, won = false;
  String notice = '아군은 벙커 안쪽에서 이동하고, 적은 외곽 경로를 따라 진입합니다.';
  bool music = true, sound = true, vibration = true;
  ui.Image? pixelSheet;

  @override
  void initState() {
    super.initState();
    _loadPixelSheet();
    hero = heroes[random.nextInt(heroes.length)];
    coins += hero.startMinerals;
    timer = Timer.periodic(const Duration(milliseconds: 350), (_) => tick());
  }

  @override
  void dispose() {
    timer?.cancel();
    pixelSheet?.dispose();
    super.dispose();
  }

  Future<void> _loadPixelSheet() async {
    try {
      final data = await rootBundle.load('assets/sprites/pixel-roster-sample.png');
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        frame.image.dispose();
        return;
      }
      setState(() => pixelSheet = frame.image);
    } catch (_) {
      // 에셋 로딩 실패 시 기존 기호 렌더링을 사용합니다.
    }
  }

  Offset _clampToFriendlyZone(Offset normalized) {
    if (_arenaSize.width <= 0 || _arenaSize.height <= 0) return const Offset(.5, .54);
    final center = Offset(_arenaSize.width * .5, _arenaSize.height * .54);
    final point = Offset(normalized.dx * _arenaSize.width, normalized.dy * _arenaSize.height);
    final delta = point - center;
    final distance = delta.distance;
    final radius = _arenaSize.width * .185;
    final bounded = distance > radius && distance > 0 ? center + delta * (radius / distance) : point;
    return Offset(
      (bounded.dx / _arenaSize.width).clamp(.03, .97).toDouble(),
      (bounded.dy / _arenaSize.height).clamp(.03, .97).toDouble(),
    );
  }

  Offset _randomAllyPosition() {
    final angle = random.nextDouble() * math.pi * 2;
    final radius = random.nextDouble() * .16;
    final aspect = _arenaSize.height <= 0 ? 1.0 : _arenaSize.width / _arenaSize.height;
    return _clampToFriendlyZone(Offset(.5 + math.cos(angle) * radius, .54 + math.sin(angle) * radius * aspect));
  }

  int _defenderAt(Offset localPosition) {
    if (_arenaSize.width <= 0 || _arenaSize.height <= 0) return -1;
    var bestIndex = -1;
    var bestDistance = _arenaSize.width * .04;
    for (var i = 0; i < defenders.length; i++) {
      final unit = defenders[i];
      final center = Offset(unit.position.dx * _arenaSize.width, unit.position.dy * _arenaSize.height);
      final distance = (center - localPosition).distance;
      if (distance < bestDistance) {
        bestDistance = distance;
        bestIndex = i;
      }
    }
    return bestIndex;
  }

  void _arenaTap(TapUpDetails details) {
    if (paused || lost || won) return;
    final index = _defenderAt(details.localPosition);
    setState(() => selectedDefenderIndex = index);
  }

  void _arenaPanStart(DragStartDetails details) {
    if (paused || lost || won) return;
    final index = _defenderAt(details.localPosition);
    if (index < 0) return;
    setState(() {
      selectedDefenderIndex = index;
      defenders[index].position = _clampToFriendlyZone(Offset(
        details.localPosition.dx / _arenaSize.width,
        details.localPosition.dy / _arenaSize.height,
      ));
      notice = defenders[index].name + ' 이동 · 사거리 ' + (defenders[index].range * 100).round().toString() + '%';
    });
  }

  void _arenaPanUpdate(DragUpdateDetails details) {
    if (paused || lost || won || selectedDefenderIndex < 0 || selectedDefenderIndex >= defenders.length) return;
    setState(() {
      defenders[selectedDefenderIndex].position = _clampToFriendlyZone(Offset(
        details.localPosition.dx / _arenaSize.width,
        details.localPosition.dy / _arenaSize.height,
      ));
    });
  }

  Offset _enemyPosition(Invader enemy) {
    const points = <Offset>[
      Offset(.5, .1704), Offset(.8784, .54), Offset(.5, .9096),
      Offset(.1216, .54), Offset(.5, .1704),
    ];
    final scaled = enemy.progress.clamp(0.0, 1.0) * 4;
    final index = scaled.floor().clamp(0, 3);
    return Offset.lerp(points[index], points[index + 1], scaled - index)!;
  }

  double _mapDistance(Offset a, Offset b) {
    final aspectScale = _arenaSize.width <= 0 ? 1.0 : _arenaSize.height / _arenaSize.width;
    final dx = a.dx - b.dx;
    final dy = (a.dy - b.dy) * aspectScale;
    return math.sqrt(dx * dx + dy * dy);
  }

  Invader? _nearestEnemyInRange(Offset position, double range) {
    Invader? closest;
    var closestDistance = double.infinity;
    for (final enemy in invaders) {
      final distance = _mapDistance(position, _enemyPosition(enemy));
      if (distance <= range && distance < closestDistance) {
        closest = enemy;
        closestDistance = distance;
      }
    }
    return closest;
  }

  void tick() {
    if (!mounted || !active || paused || lost || won) return;
    setState(() {
      elapsed += .35;
      elapsedTicks++;
      spawnTicks++;
      attackTicks++;
      // 웨이브 적 수량은 문서에서 확정되지 않아 기존 프로토타입 수식을 임시 유지한다.
      final total = 7 + wave * 2;
      if (spawned < total && spawnTicks >= 4) {
        spawnTicks = 0;
        final isBoss = wave % 5 == 0 && spawned == total - 1;
        final spec = roundSpecs[wave - 1];
        final enemy = Invader(spec);
        enemy.initialize();
        if (!isBoss && spec.boss) {
          final fallback = roundSpecs[wave - 2 < 0 ? 0 : wave - 2];
          final normal = Invader(fallback);
          normal.initialize();
          invaders.add(normal);
        } else {
          invaders.add(enemy);
        }
        spawned++;
      }
      for (final enemy in invaders) {
        enemy.progress += enemy.boss ? .005 : .009;
      }
      for (final enemy in invaders) {
        if (enemy.progress >= 1) enemy.progress -= 1;
      }
      if (invaders.length >= enemyLimit) {
        lost = true;
        active = false;
        notice = '적 수가 침투 한계 ' + enemyLimit.toString() + '기에 도달했습니다.';
      }
      if (!lost && attackTicks >= 3 && invaders.isNotEmpty) {
        attackTicks = 0;
        final damageByTarget = <Invader, int>{};
        for (final unit in defenders) {
          final target = _nearestEnemyInRange(unit.position, unit.range);
          if (target != null) {
            final damage = unit.damage + upgradeLevels[unit.weapon.index] * 40;
            damageByTarget[target] = (damageByTarget[target] ?? 0) + damage;
          }
        }
        if (hero.attacks) {
          final heroTarget = _nearestEnemyInRange(const Offset(.5, .285), .42);
          if (heroTarget != null) damageByTarget[heroTarget] = (damageByTarget[heroTarget] ?? 0) + 600;
        }
        for (final entry in damageByTarget.entries) {
          final target = entry.key;
          if (!invaders.contains(target)) continue;
          target.hit(entry.value);
          if (target.totalHealth <= 0 || target.hp <= 0) {
            invaders.remove(target);
            kills++;
            coins += target.boss ? 32 : 9;
            notice = target.boss ? target.spec.name + ' 처치 · 미네랄 +32' : target.spec.name + ' 처치 · 미네랄 +9';
          }
        }
      }
      if (!lost && spawned >= total && invaders.isEmpty && active) {
        if (wave >= 50) {
          won = true;
          active = false;
          notice = '50라운드 생존 · 작전 성공';
        } else {
          wave++;
          spawned = 0;
          spawnTicks = 0;
          coins += 25;
          notice = '웨이브 방어 성공 · 보너스 미네랄 +25';
        }
      }
    });
  }

  void summon() {
    if (coins < 20 || defenders.length >= 30 || lost || won) {
      setState(() => notice = coins < 20 ? '미네랄이 부족합니다.' : '아군 30기 배치 한도에 도달했습니다.');
      return;
    }
    setState(() {
      coins -= 20;
      final roll = random.nextDouble();
      final rank = roll < .012 ? Rank.legendary : roll < .09 ? Rank.epic : roll < .32 ? Rank.rare : Rank.common;
      final entry = allyPool[random.nextInt(allyPool.length)];
      defenders.add(Defender(entry.$1, entry.$2, rank, entry.$3, entry.$4, position: _randomAllyPosition()));
      selectedDefenderIndex = defenders.length - 1;
      notice = rank.label + ' ' + entry.$1 + ' 소환 성공 · 드래그해 이동';
    });
  }

  bool get canCombine {
    if (selectedForCombine.length != 3) return false;
    final chosen = selectedForCombine.map((i) => defenders[i]).toList();
    final first = chosen.first;
    return first.rank != Rank.legendary &&
        chosen.every((unit) => unit.name == first.name && unit.rank == first.rank);
  }

  String get combineButtonLabel {
    if (selectedForCombine.length < 3) return '조합 선택 ' + selectedForCombine.length.toString() + ' / 3';
    final chosen = selectedForCombine.map((i) => defenders[i]).toList();
    final first = chosen.first;
    if (!chosen.every((unit) => unit.name == first.name && unit.rank == first.rank)) return '같은 유닛 3기 필요';
    if (first.rank == Rank.legendary) return '전설 · 최고 등급';
    return '조합 실행';
  }

  void toggleCombineSelection(int index) {
    if (index < 0 || index >= defenders.length) return;
    setState(() {
      if (selectedForCombine.contains(index)) {
        selectedForCombine.remove(index);
      } else if (selectedForCombine.length >= 3) {
        notice = '조합을 위해 유닛 3기만 선택할 수 있습니다.';
        return;
      } else {
        selectedForCombine.add(index);
      }
      if (selectedForCombine.length == 3) {
        final chosen = selectedForCombine.map((i) => defenders[i]).toList();
        final first = chosen.first;
        if (!chosen.every((unit) => unit.name == first.name && unit.rank == first.rank)) {
          notice = '같은 이름·같은 등급의 유닛 3기를 선택하세요.';
        } else if (first.rank == Rank.legendary) {
          notice = '전설은 최고 등급이라 더 조합할 수 없습니다.';
        } else {
          notice = first.name + ' 3기 조합 가능 · 다음 등급 랜덤 유닛';
        }
      } else {
        notice = '같은 이름·같은 등급의 아군 3기를 선택하세요.';
      }
    });
  }

  void combineSelected() {
    if (!canCombine) return;
    final indices = selectedForCombine.toList()..sort();
    final source = defenders[indices.first];
    final nextRank = Rank.values[source.rank.index + 1];
    final position = Offset(
      indices.fold<double>(0, (sum, i) => sum + defenders[i].position.dx) / 3,
      indices.fold<double>(0, (sum, i) => sum + defenders[i].position.dy) / 3,
    );
    final entry = allyPool[random.nextInt(allyPool.length)];
    setState(() {
      for (final index in indices.reversed) {
        defenders.removeAt(index);
      }
      final result = Defender(entry.$1, entry.$2, nextRank, entry.$3, entry.$4, position: _clampToFriendlyZone(position));
      defenders.add(result);
      selectedForCombine.clear();
      selectedDefenderIndex = defenders.length - 1;
      notice = source.name + ' 3기 조합 → ' + nextRank.label + ' ' + result.name;
    });
  }

  void upgradeWeapon(WeaponGroup group) {
    final level = upgradeLevels[group.index];
    if (!group.costKnown) {
      setState(() => notice = group.label + ' 비용은 맵 기본 설정을 추가 확인해야 합니다.');
      return;
    }
    final cost = group.costAt(level);
    if (coins < cost) {
      setState(() => notice = '미네랄이 부족합니다. 필요량: ' + cost.toString());
      return;
    }
    setState(() {
      coins -= cost;
      upgradeLevels[group.index]++;
      notice = group.label + ' ' + (level + 1).toString() + '단계 강화';
    });
  }

  void pauseToggle() => setState(() {
        paused = !paused;
        notice = paused ? '전투 일시정지' : '전투 재개';
      });

  void restart() {
    timer?.cancel();
    setState(() {
      defenders.clear();
      invaders.clear();
      selectedForCombine.clear();
      upgradeLevels.fillRange(0, 8, 0);
      hero = heroes[random.nextInt(heroes.length)];
      coins = 120 + hero.startMinerals;
      wave = 1;
      selectedDefenderIndex = -1;
      kills = spawned = spawnTicks = attackTicks = elapsedTicks = 0;
      elapsed = 0;
      active = true;
      paused = lost = won = false;
      notice = '새 생존 전투가 시작됐습니다.';
      timer = Timer.periodic(const Duration(milliseconds: 350), (_) => tick());
    });
  }

  void showHero() => showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1B232B),
          title: Text(hero.name, style: const TextStyle(fontWeight: FontWeight.w900)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(hero.faction.label + ' 영웅 · 12시 고정 배치'),
            const SizedBox(height: 10),
            Text(hero.ability),
            const SizedBox(height: 10),
            Text(hero.attacks ? '전투 공격 가능 · 영웅은 강화되지 않습니다.' : '지원 영웅 · 영웅은 뽑기 대상이 아니며 강화되지 않습니다.',
                style: const TextStyle(color: Color(0xFFB5C0C7), fontSize: 12)),
          ]),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('확인'))],
        ),
      );

  void showSettings() => showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF171E24),
        builder: (context) => StatefulBuilder(builder: (context, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('설정', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              SwitchListTile(title: const Text('배경 음악'), value: music, onChanged: (v) { setState(() => music = v); setSheet(() => music = v); }),
              SwitchListTile(title: const Text('효과음'), value: sound, onChanged: (v) { setState(() => sound = v); setSheet(() => sound = v); }),
              SwitchListTile(title: const Text('진동'), value: vibration, onChanged: (v) { setState(() => vibration = v); setSheet(() => vibration = v); }),
            ]),
          ),
        )),
      );

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final contentWidth = math.max(1.0, math.min(width, 700.0) - 28).toDouble();
    final fieldHeight = math.max(320.0, math.min(470.0, width * .95)).toDouble();
    _arenaSize = Size(contentWidth, fieldHeight);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(children: [
              header(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
                  children: [
                    status(),
                    const SizedBox(height: 10),
                    arena(width),
                    const SizedBox(height: 10),
                    message(),
                    const SizedBox(height: 12),
                    heroCard(),
                    const SizedBox(height: 12),
                    roster(),
                    const SizedBox(height: 12),
                    commandPanel(),
                    const SizedBox(height: 8),
                    const Text('소환 확률  일반 68% · 희귀 23% · 영웅 7.8% · 전설 1.2%',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Color(0xFF8C969D))),
                    const SizedBox(height: 6),
                    const Text('웨이브별 적 수와 일부 강화 비용은 원본 트리거 대조 전까지 임시 또는 미확정입니다.',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 9, color: Color(0xFF727D85))),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget header() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 14, 10),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: const Color(0xFF25313A), borderRadius: BorderRadius.circular(9), border: Border.all(color: steel)),
            child: const Icon(Icons.shield_outlined, color: cyan),
          ),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('운명 방어대', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: .5)),
            Text('LUCKY DEFENSE  ·  SURVIVAL', style: TextStyle(fontSize: 9, color: Color(0xFF9BA5AA), letterSpacing: 1)),
          ])),
          IconButton(tooltip: paused ? '전투 재개' : '일시정지', onPressed: pauseToggle, icon: Icon(paused ? Icons.play_arrow : Icons.pause)),
          IconButton(tooltip: '설정', onPressed: showSettings, icon: const Icon(Icons.settings_outlined)),
        ]),
      );

  Widget status() => Row(children: [
        stat('생존 라운드', wave.toString().padLeft(2, '0') + ' / 50', cyan),
        const SizedBox(width: 7),
        stat('생존 시간', formatTime(elapsed), const Color(0xFFD3D9DC)),
        const SizedBox(width: 7),
        stat('적 수', invaders.length.toString() + ' / ' + enemyLimit.toString(), red),
        const SizedBox(width: 7),
        stat('미네랄', coins.toString(), amber),
      ]);

  Widget stat(String title, String value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          decoration: BoxDecoration(color: panel, border: Border.all(color: const Color(0xFF3A4349)), borderRadius: BorderRadius.circular(7)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Color(0xFFAAB3B8))),
            const SizedBox(height: 3),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: color)),
          ]),
        ),
      );

  Widget arena(double width) => Container(
        height: _arenaSize.height,
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFF78838A), width: 1.2), borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 18)]),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned.fill(child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: _arenaTap,
            onPanStart: _arenaPanStart,
            onPanUpdate: _arenaPanUpdate,
            child: CustomPaint(painter: BattleMapPainter(defenders, invaders, wave, elapsed, hero.name, hero.faction, paused, selectedDefenderIndex, pixelSheet)),
          )),
          Positioned(left: 9, top: 9, child: tag('작전 ' + wave.toString().padLeft(2, '0'), cyan)),
          Positioned(right: 9, top: 9, child: tag('적 ' + invaders.length.toString() + '  ·  처치 ' + kills.toString(), const Color(0xFFD1D7D9))),
          Positioned(left: 9, bottom: 9, child: tag('드래그 이동 · 선택 시 사거리', const Color(0xFF8CC5A5))),
          Positioned(right: 9, bottom: 9, child: tag('적 외곽 경로', const Color(0xFFE18471))),
          if (paused || lost || won)
            Positioned.fill(child: Container(
              color: const Color(0xBB080B0E),
              child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(paused ? Icons.pause_circle_outline : (won ? Icons.verified_outlined : Icons.warning_amber_rounded), color: won ? amber : red, size: 46),
                const SizedBox(height: 7),
                Text(paused ? '일시정지' : (won ? '작전 성공' : '방어 실패'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                if (!paused) Text('최종 라운드 ' + wave.toString() + ' · 처치 ' + kills.toString(), style: const TextStyle(color: Color(0xFFBDC5C9))),
                if (!paused) TextButton(onPressed: restart, child: const Text('다시 시작')),
              ])),
            )),
        ]),
      );

  Widget tag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xE9161C20), borderRadius: BorderRadius.circular(5), border: Border.all(color: color.withValues(alpha: .55))),
        child: Text(text, style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w800)),
      );

  Widget message() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(color: const Color(0xFF171E23), border: Border(left: BorderSide(color: amber, width: 3)), borderRadius: BorderRadius.circular(5)),
        child: Row(children: [
          const Icon(Icons.info_outline, color: amber, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(notice, style: const TextStyle(fontSize: 11, color: Color(0xFFD6DCDF)))),
        ]),
      );

  Widget heroCard() => InkWell(
        onTap: showHero,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(color: const Color(0xFF171E23), border: Border.all(color: const Color(0xFF59656B)), borderRadius: BorderRadius.circular(7)),
          child: Row(children: [
            Container(width: 42, height: 42, decoration: BoxDecoration(color: const Color(0xFF28343A), border: Border.all(color: amber), borderRadius: BorderRadius.circular(6)),
              child: Icon(hero.attacks ? Icons.person : Icons.support_agent, color: amber)),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('12시 고정 영웅  ·  ' + hero.faction.label, style: const TextStyle(fontSize: 9, color: Color(0xFFADB7BC))),
              Text(hero.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
            ])),
            const Text('능력 보기', style: TextStyle(fontSize: 10, color: cyan)),
            const SizedBox(width: 3),
            const Icon(Icons.chevron_right, size: 17, color: cyan),
          ]),
        ),
      );

  Widget roster() => Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(color: panel, border: Border.all(color: const Color(0xFF39444B)), borderRadius: BorderRadius.circular(7)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('아군 방어 유닛', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            const SizedBox(width: 7),
            Text(defenders.length.toString() + ' / 30', style: const TextStyle(color: Color(0xFF9BA5AA), fontSize: 10)),
            const Spacer(),
            Text('조합 선택 ' + selectedForCombine.length.toString() + ' / 3', style: const TextStyle(fontSize: 9, color: Color(0xFFD7B36A))),
          ]),
          const SizedBox(height: 6),
          const Text('같은 이름·같은 등급 3기 → 다음 등급 랜덤 유닛', style: TextStyle(fontSize: 9, color: Color(0xFF9BA5AA))),
          const SizedBox(height: 8),
          if (defenders.isEmpty)
            Container(height: 54, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFF101519), borderRadius: BorderRadius.circular(5)),
              child: const Text('랜덤 소환으로 아군을 배치하세요', style: TextStyle(fontSize: 11, color: Color(0xFF8C969D))))
          else
            Wrap(spacing: 6, runSpacing: 6, children: defenders.asMap().entries.map((entry) {
              final u = entry.value;
              final selected = selectedForCombine.contains(entry.key);
              return InkWell(
                onTap: () => toggleCombineSelection(entry.key),
                borderRadius: BorderRadius.circular(5),
                child: Container(width: 78, padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF302A1C) : const Color(0xFF11171B),
                    border: Border.all(color: selected ? amber : u.rank.color.withValues(alpha: .7), width: selected ? 2 : 1),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Column(children: [
                    Text(u.symbol, style: TextStyle(fontSize: 20, color: u.rank.color)),
                    Text(u.rank.label, style: TextStyle(fontSize: 8, color: u.rank.color, fontWeight: FontWeight.w800)),
                    Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9)),
                    Text('공격 ' + u.damage.toString(), style: const TextStyle(fontSize: 8, color: Color(0xFFADB7BC))),
                    Text('사거리 ' + (u.range * 100).round().toString() + '%', style: const TextStyle(fontSize: 8, color: Color(0xFF8FC7B2))),
                  ]),
                ),
              );
            }).toList()),
        ]),
      );

  Widget commandPanel() => Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(color: panel, border: Border.all(color: const Color(0xFF39444B)), borderRadius: BorderRadius.circular(7)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('전투 명령', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
            const Spacer(),
            if (lost || won) TextButton.icon(onPressed: restart, icon: const Icon(Icons.replay, size: 17), label: const Text('다시 시작')),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: FilledButton.icon(
              onPressed: canCombine && !lost && !won ? combineSelected : null,
              icon: const Icon(Icons.merge_type, size: 18),
              label: Text(combineButtonLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
              style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8C713D), foregroundColor: const Color(0xFFFFF4D8), disabledBackgroundColor: const Color(0xFF252A2D)),
            )),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(
              onPressed: lost || won ? null : summon,
              icon: const Icon(Icons.casino_outlined, size: 17),
              label: const Text('랜덤 소환 · 20', maxLines: 1, overflow: TextOverflow.ellipsis),
            )),
          ]),
          const SizedBox(height: 10),
          const Text('무기 업그레이드  ·  미네랄 보유 시 즉시 강화', style: TextStyle(fontSize: 10, color: Color(0xFFAEB8BD))),
          const SizedBox(height: 8),
          SizedBox(height: 80, child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: WeaponGroup.values.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (context, i) {
              final g = WeaponGroup.values[i];
              final level = upgradeLevels[i];
              final known = g.costKnown;
              final cost = g.costAt(level);
              return SizedBox(width: 125, child: OutlinedButton(
                onPressed: lost || won ? null : () => upgradeWeapon(g),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: known ? const Color(0xFF9C865F) : const Color(0xFF51595E)),
                  backgroundColor: const Color(0xFF11171B),
                  padding: const EdgeInsets.all(7),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
                ),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(g.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Color(0xFFE0E4E5))),
                  Text('Lv. ' + level.toString(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: amber)),
                  Text(known ? '강화 ' + cost.toString() + ' 미네랄' : '비용 확인 필요',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 8, color: known ? const Color(0xFFADB7BC) : const Color(0xFFD78B78))),
                ]),
              ));
            },
          )),
        ]),
      );

  String formatTime(double seconds) {
    final whole = seconds.floor();
    return (whole ~/ 60).toString().padLeft(2, '0') + ':' + (whole % 60).toString().padLeft(2, '0');
  }
}

class BattleMapPainter extends CustomPainter {
  BattleMapPainter(this.defenders, this.invaders, this.wave, this.elapsed, this.heroName, this.heroFaction, this.paused, this.selectedIndex, this.pixelSheet);
  final List<Defender> defenders;
  final List<Invader> invaders;
  final int wave;
  final double elapsed;
  final String heroName;
  final Faction heroFaction;
  final bool paused;
  final int selectedIndex;
  final ui.Image? pixelSheet;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF111820), Color(0xFF252B2D), Color(0xFF11171A)],
      stops: [0, .48, 1],
    ).createShader(rect));
    for (var i = 0; i < 44; i++) {
      final x = (math.sin(i * 31.7) * .5 + .5) * size.width;
      final y = (math.cos(i * 17.9) * .5 + .5) * size.height;
      canvas.drawCircle(Offset(x, y), (i % 3 + 1).toDouble(), Paint()..color = const Color(0xFFB9C2C5).withValues(alpha: .08 + (i % 4) * .025));
    }

    final center = Offset(size.width * .5, size.height * .54);
    final rx = size.width * .43, ry = size.height * .42;
    Path diamond(double scale) => Path()
      ..moveTo(center.dx, center.dy - ry * scale)
      ..lineTo(center.dx + rx * scale, center.dy)
      ..lineTo(center.dx, center.dy + ry * scale)
      ..lineTo(center.dx - rx * scale, center.dy)
      ..close();

    canvas.drawPath(diamond(1), Paint()..color = const Color(0xFF3C4241));
    canvas.drawPath(diamond(.94), Paint()..color = const Color(0xFF545A58));
    canvas.drawPath(diamond(.90), Paint()..color = const Color(0xFF676A66));
    canvas.drawPath(diamond(.84), Paint()..color = const Color(0xFF424846));
    canvas.drawPath(diamond(.81), Paint()..color = const Color(0xFF353D3D));

    final outer = Paint()..color = const Color(0xFF9BA19F)..style = PaintingStyle.stroke..strokeWidth = 4;
    canvas.drawPath(diamond(1), outer);
    canvas.drawPath(diamond(.94), Paint()..color = const Color(0xFF272D30)..style = PaintingStyle.stroke..strokeWidth = 3);
    canvas.drawPath(diamond(.81), Paint()..color = const Color(0xFF929895)..style = PaintingStyle.stroke..strokeWidth = 3);
    canvas.drawPath(diamond(.73), Paint()..color = const Color(0xFF58625F)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    final floor = Paint()..color = const Color(0xFF1B2324).withValues(alpha: .42)..strokeWidth = 1;
    for (var i = 0; i < 115; i++) {
      final x = (math.sin(i * 12.31) * .5 + .5) * size.width;
      final y = (math.cos(i * 6.79) * .5 + .5) * size.height;
      final p = Offset(x, y);
      if (diamond(1).contains(p)) {
        canvas.drawLine(p, p + Offset((i % 8 + 2).toDouble(), (i % 5 - 2).toDouble()), floor);
      }
    }

    for (var i = 0; i < 4; i++) {
      final t = i / 4;
      final p = diamondPoint(center, rx * .9, ry * .9, t);
      drawBunker(canvas, p, i.isEven);
    }

    final orbit = Paint()..color = const Color(0xFF9BBBA8).withValues(alpha: .6)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    canvas.drawCircle(center, size.width * .20, orbit);
    canvas.drawCircle(center, size.width * .135, Paint()..color = const Color(0xFF737E79).withValues(alpha: .5)..style = PaintingStyle.stroke..strokeWidth = 1);

    final heroAt = Offset(center.dx, center.dy - size.height * .255);
    if (pixelSheet != null) {
      drawPixelSprite(canvas, heroAt, heroFaction.spriteIndex, 42, label: heroName);
    } else {
      drawUnit(canvas, heroAt, 12, const Color(0xFFE3C47C), '★', label: heroName, fixed: true);
    }

    for (var i = 0; i < defenders.length; i++) {
      final u = defenders[i];
      final p = Offset(u.position.dx * size.width, u.position.dy * size.height);
      if (i == selectedIndex) {
        final range = u.range * size.width;
        canvas.drawCircle(p, range, Paint()..color = u.rank.color.withValues(alpha: .08));
        canvas.drawCircle(p, range, Paint()..color = u.rank.color.withValues(alpha: .75)..style = PaintingStyle.stroke..strokeWidth = 1.5);
      }
      if (pixelSheet != null) {
        drawPixelSprite(canvas, p, u.faction.spriteIndex, 34, label: i == selectedIndex ? u.name : null);
      } else {
        drawUnit(canvas, p, 9 + u.level.clamp(0, 6).toDouble(), u.rank.color, u.symbol, label: i == selectedIndex ? u.name : null);
      }
    }

    for (final enemy in invaders) {
      final p = diamondPoint(center, rx * .88, ry * .88, enemy.progress % 1);
      final color = enemy.boss ? const Color(0xFFE07A62) : const Color(0xFFB95551);
      if (pixelSheet != null) {
        drawPixelSprite(canvas, p, 3, enemy.boss ? 43 : 29);
      } else {
        drawUnit(canvas, p, enemy.boss ? 13 : 8, color, enemy.boss ? '◆' : '✦');
      }
      final barWidth = enemy.boss ? 30.0 : 20.0;
      final ratio = (enemy.totalHealth / enemy.maxTotal).clamp(0.0, 1.0).toDouble();
      final bar = Rect.fromCenter(center: p - const Offset(0, 13), width: barWidth, height: 3);
      canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(2)), Paint()..color = const Color(0xFF171A1C));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * ratio, bar.height), const Radius.circular(2)), Paint()..color = color);
    }

    drawText(canvas, '적 수 한계 도달 시 패배', Offset(size.width * .5, center.dy + 18), const Color(0xFFC2C9C8), 8, false);
    if (paused) {
      canvas.drawRect(rect, Paint()..color = const Color(0x55000000));
    }
    drawText(canvas, 'INNER BUNKER  ·  ROUND ' + wave.toString(), Offset(size.width * .5, size.height * .10), const Color(0xFFC2C9C8), 9, true);
  }

  Offset diamondPoint(Offset center, double rx, double ry, double progress) {
    final p = ((progress % 1) + 1) % 1;
    final points = [
      Offset(center.dx, center.dy - ry),
      Offset(center.dx + rx, center.dy),
      Offset(center.dx, center.dy + ry),
      Offset(center.dx - rx, center.dy),
      Offset(center.dx, center.dy - ry),
    ];
    final scaled = p * 4;
    final index = scaled.floor();
    return Offset.lerp(points[index], points[index + 1], scaled - index)!;
  }

  void drawBunker(Canvas canvas, Offset center, bool horizontal) {
    final rect = Rect.fromCenter(center: center, width: horizontal ? 38 : 24, height: horizontal ? 23 : 35);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), Paint()..color = const Color(0xFF252D31));
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)), Paint()..color = const Color(0xFF9BA39F)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawLine(Offset(rect.left + 4, rect.center.dy), Offset(rect.right - 4, rect.center.dy), Paint()..color = const Color(0xFF59645F)..strokeWidth = 2);
  }

  void drawPixelSprite(Canvas canvas, Offset center, int spriteIndex, double height, {String? label}) {
    final image = pixelSheet;
    if (image == null) return;
    final cellWidth = image.width / 4;
    final source = Rect.fromLTWH(cellWidth * spriteIndex, 0, cellWidth, image.height.toDouble());
    final destination = Rect.fromCenter(
      center: center,
      width: height * cellWidth / image.height,
      height: height,
    );
    canvas.drawImageRect(image, source, destination, Paint()..filterQuality = FilterQuality.none);
    if (label != null) {
      drawText(canvas, label, center + Offset(0, height * .5 + 6), const Color(0xFFE2E5E4), 8, true);
    }
  }

  void drawUnit(Canvas canvas, Offset center, double radius, Color color, String symbol, {String? label, bool fixed = false}) {
    canvas.drawCircle(center, radius + 3, Paint()..color = color.withValues(alpha: .18));
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF20282B));
    canvas.drawCircle(center, radius, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = fixed ? 2 : 1.5);
    final text = TextPainter(text: TextSpan(text: symbol, style: TextStyle(color: color, fontSize: fixed ? 12 : 10, fontWeight: FontWeight.w900)), textDirection: TextDirection.ltr)..layout();
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
    if (label != null) drawText(canvas, label, center + Offset(0, radius + 8), const Color(0xFFE2E5E4), 8, true);
  }

  void drawText(Canvas canvas, String text, Offset center, Color color, double size, bool bold) {
    final painter = TextPainter(text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)), textDirection: TextDirection.ltr)..layout();
    painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant BattleMapPainter old) => true;
}
