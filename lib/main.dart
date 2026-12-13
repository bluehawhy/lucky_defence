import 'dart:async';
import 'dart:math' as math;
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
        Rank.epic => '영웅',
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

enum Race { terran, protoss, zerg, other }
extension RaceInfo on Race {
  String get label => switch (this) {
        Race.terran => '테란',
        Race.protoss => '프로토스',
        Race.zerg => '저그',
        Race.other => '기타',
      };
}

enum WeaponGroup {
  terranInfantry,
  terranVehicle,
  terranAir,
  zergMelee,
  zergMissile,
  zergAir,
  protossGround,
  protossAir,
}
extension WeaponInfo on WeaponGroup {
  String get label => switch (this) {
        WeaponGroup.terranInfantry => '테란 보병 무기',
        WeaponGroup.terranVehicle => '테란 차량 무기',
        WeaponGroup.terranAir => '테란 우주선 무기',
        WeaponGroup.zergMelee => '저그 근접 무기',
        WeaponGroup.zergMissile => '저그 미사일 무기',
        WeaponGroup.zergAir => '저그 비행 무기',
        WeaponGroup.protossGround => '프로토스 지상 무기',
        WeaponGroup.protossAir => '프로토스 공중 무기',
      };
  bool get costKnown => index == 0 || index == 3 || index == 6 || index == 7;
  int costAt(int level) => 25 + 5 * level;
}

class Hero {
  const Hero(this.name, this.race, this.ability, {this.attacks = false, this.startMinerals = 0});
  final String name;
  final Race race;
  final String ability;
  final bool attacks;
  final int startMinerals;
}

const List<Hero> heroes = [
  Hero('짐 레이너', Race.terran, '테란 보병 무기 공업 적용. 마린 12기 보유 시 미네랄 200', attacks: true),
  Hero('피닉스(질럿)', Race.protoss, '프로토스 기본 공업 4단계'),
  Hero('다고스', Race.zerg, '저그 기본 공업 3단계, 시작 미네랄 +30', startMinerals: 30),
  Hero('제라드 듀갈', Race.terran, '유니크 확률 감소, 히든 이상 확률 2배'),
  Hero('젤나가', Race.other, '기타 기본 공업 4단계, 시작 미네랄 +10', startMinerals: 10),
  Hero('토라스크', Race.zerg, '저그 공업 적용. 울트라리스크 보유 시 1기 추가', attacks: true),
  Hero('혼종', Race.other, '기타 공업 적용. 저그·프로토스 조합 효과', attacks: true),
  Hero('아르타니스', Race.protoss, '프로토스 기본 공업 3단계, 시작 미네랄 +30', startMinerals: 30),
  Hero('아크튜러스 멩스크', Race.terran, '테란 기본 공업 3단계, 시작 미네랄 +30', startMinerals: 30),
  Hero('인페스티드 듀란', Race.zerg, '커먼·노멀 등장 확률 교체', attacks: true),
  Hero('헌터 킬러', Race.zerg, '노멀 히드라리스크 획득 시 미네랄 20'),
  Hero('아몬', Race.other, '모든 유닛 기본 공업 2단계, 시작 미네랄 +50', startMinerals: 50),
  Hero('태사다르', Race.protoss, '커먼 질럿 획득 시 미네랄 25'),
  Hero('오버마인드', Race.zerg, '저그 기본 공업 5단계'),
  Hero('에드먼드 듀크', Race.terran, '테란 공업 적용. 히든 시즈 탱크 4기 보유 시 2기 추가', attacks: true),
  Hero('알렉세이 스투코프', Race.terran, '공격 주기마다 적 우클릭 시 락다운', attacks: true),
  Hero('라자갈', Race.protoss, '라운드 시작 시 8% 확률로 히든 다크 템플러 획득'),
  Hero('제라툴', Race.protoss, '프로토스 공업 적용. 히든 다크 템플러 4기 보유 시 2기 추가', attacks: true),
  Hero('인페스티드 케리건', Race.zerg, '인스네어 자동 사용. 커먼 저글링 획득 시 미네랄 15', attacks: true),
  Hero('플래그', Race.other, '등급별 유닛 종류를 모두 모으면 미네랄 70'),
  Hero('피닉스(드라군)', Race.protoss, '커먼 질럿을 노멀 드라군으로 교체. 드라군 12기 보유 시 프로토스 공업 +3'),
  Hero('사라 케리건', Race.zerg, '적 처치 시 7% 확률로 미네랄 보상 3배', attacks: true),
];

class EnemySpec {
  const EnemySpec(this.name, this.hp, this.shield, this.armor, {this.boss = false});
  final String name;
  final int hp, shield, armor;
  final bool boss;
}

const List<EnemySpec> roundSpecs = [
  EnemySpec('마린', 10, 100, 0),
  EnemySpec('파이어뱃', 30, 100, 0),
  EnemySpec('메딕', 80, 100, 0),
  EnemySpec('고스트', 140, 100, 0),
  EnemySpec('배럭', 1000, 100, 1, boss: true),
  EnemySpec('저글링', 230, 100, 1),
  EnemySpec('히드라리스크', 260, 100, 1),
  EnemySpec('럴커', 300, 100, 1),
  EnemySpec('울트라리스크', 400, 100, 1),
  EnemySpec('해처리', 3000, 100, 3, boss: true),
  EnemySpec('질럿', 600, 100, 2),
  EnemySpec('드라군', 580, 200, 3),
  EnemySpec('하이 템플러', 800, 300, 3),
  EnemySpec('다크 템플러', 800, 400, 4),
  EnemySpec('게이트웨이', 5000, 3000, 5, boss: true),
  EnemySpec('벌쳐', 1000, 100, 5),
  EnemySpec('골리앗', 1500, 100, 6),
  EnemySpec('시즈 탱크', 1800, 100, 8),
  EnemySpec('스파이더 마인', 1700, 100, 9),
  EnemySpec('팩토리', 9999, 9999, 10, boss: true),
  EnemySpec('뮤탈리스크', 3000, 100, 10),
  EnemySpec('가디언', 4000, 100, 15),
  EnemySpec('스커지', 1000, 100, 255),
  EnemySpec('디바우러', 3800, 100, 16),
  EnemySpec('하이브', 100, 30000, 255, boss: true),
  EnemySpec('셔틀', 3500, 2500, 20),
  EnemySpec('옵저버', 4000, 3000, 20),
  EnemySpec('리버', 6000, 6000, 24),
  EnemySpec('아칸', 100, 9999, 255),
  EnemySpec('넥서스', 100, 65000, 255, boss: true),
  EnemySpec('드랍쉽', 9999, 9999, 25),
  EnemySpec('레이스', 10000, 10000, 28),
  EnemySpec('사이언스 베슬', 6000, 6000, 255),
  EnemySpec('배틀크루저', 15000, 10000, 30),
  EnemySpec('스타포트', 80000, 30000, 30, boss: true),
  EnemySpec('브루들링', 16000, 10000, 32),
  EnemySpec('퀸', 16500, 12000, 34),
  EnemySpec('에그', 10000, 10000, 255),
  EnemySpec('라바', 20000, 20000, 35),
  EnemySpec('오버마인드', 100000, 40000, 50, boss: true),
  EnemySpec('스카웃', 25000, 30000, 40),
  EnemySpec('인터셉터', 35000, 20000, 40),
  EnemySpec('아비터', 30000, 10000, 255),
  EnemySpec('캐리어', 40000, 20000, 45),
  EnemySpec('워프 게이트', 200000, 65000, 60, boss: true),
  EnemySpec('라그나사우르', 50000, 12000, 50),
  EnemySpec('스캔티드', 60000, 20000, 50),
  EnemySpec('우르사돈', 65000, 10000, 255),
  EnemySpec('카카루', 75000, 30000, 50),
  EnemySpec('젤나가 템플', 600000, 65000, 100, boss: true),
];

class Defender {
  Defender(this.name, this.symbol, this.rank, this.weapon, this.race);
  final String name, symbol;
  final Rank rank;
  final WeaponGroup weapon;
  final Race race;
  int level = 1;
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

const allyPool = <(String, String, WeaponGroup, Race)>[
  ('마린', '♟', WeaponGroup.terranInfantry, Race.terran),
  ('파이어뱃', '♨', WeaponGroup.terranInfantry, Race.terran),
  ('질럿', '⚔', WeaponGroup.protossGround, Race.protoss),
  ('드라군', '⬢', WeaponGroup.protossGround, Race.protoss),
  ('저글링', '◆', WeaponGroup.zergMelee, Race.zerg),
  ('히드라리스크', '✣', WeaponGroup.zergMissile, Race.zerg),
  ('골리앗', '▣', WeaponGroup.terranVehicle, Race.terran),
  ('뮤탈리스크', '✦', WeaponGroup.zergAir, Race.zerg),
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
  late Hero hero;
  Timer? timer;
  int coins = 120, wave = 1, core = 100, kills = 0;
  int spawned = 0, spawnTicks = 0, attackTicks = 0, elapsedTicks = 0;
  double elapsed = 0;
  bool active = true, paused = false, lost = false, won = false;
  String notice = '아군은 벙커 안쪽에서 이동하고, 적은 외곽 경로를 따라 진입합니다.';
  bool music = true, sound = true, vibration = true;

  @override
  void initState() {
    super.initState();
    hero = heroes[random.nextInt(heroes.length)];
    coins += hero.startMinerals;
    timer = Timer.periodic(const Duration(milliseconds: 350), (_) => tick());
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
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
      final leaked = invaders.where((e) => e.progress >= 1).toList();
      for (final enemy in leaked) {
        invaders.remove(enemy);
        core = math.max(0, core - (enemy.boss ? 5 : 1)).toInt();
        notice = enemy.boss ? '보스가 방어선을 통과했습니다. 코어 피해!' : '적이 방어선을 통과했습니다.';
      }
      if (attackTicks >= 3 && invaders.isNotEmpty) {
        attackTicks = 0;
        final target = invaders.reduce((a, b) => a.progress > b.progress ? a : b);
        var totalDamage = defenders.fold<int>(0, (sum, unit) {
          final upgrade = upgradeLevels[unit.weapon.index];
          return sum + unit.damage + upgrade * 40;
        });
        if (hero.attacks) totalDamage += 600;
        if (totalDamage > 0) target.hit(totalDamage);
        if (target.totalHealth <= 0 || target.hp <= 0) {
          invaders.remove(target);
          kills++;
          coins += target.boss ? 32 : 9;
          notice = target.boss ? target.spec.name + ' 처치 · 코인 +32' : target.spec.name + ' 처치 · 코인 +9';
        }
      }
      if (core <= 0) {
        core = 0;
        lost = true;
        active = false;
        notice = '방어선이 무너졌습니다.';
      } else if (spawned >= total && invaders.isEmpty && active) {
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
    if (coins < 20 || defenders.length >= 8 || lost || won) {
      setState(() => notice = coins < 20 ? '미네랄이 부족합니다.' : '아군 배치 한도에 도달했습니다.');
      return;
    }
    setState(() {
      coins -= 20;
      final roll = random.nextDouble();
      final rank = roll < .012 ? Rank.legendary : roll < .09 ? Rank.epic : roll < .32 ? Rank.rare : Rank.common;
      final entry = allyPool[random.nextInt(allyPool.length)];
      defenders.add(Defender(entry.$1, entry.$2, rank, entry.$3, entry.$4));
      notice = rank.label + ' ' + entry.$1 + ' 소환 성공';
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
      upgradeLevels.fillRange(0, 8, 0);
      hero = heroes[random.nextInt(heroes.length)];
      coins = 120 + hero.startMinerals;
      wave = 1;
      core = 100;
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
            Text(hero.race.label + ' 영웅 · 12시 고정 배치'),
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
        stat('코어', core.toString() + ' / 100', red),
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
        height: math.max(320.0, math.min(470.0, width * .95)).toDouble(),
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFF78838A), width: 1.2), borderRadius: BorderRadius.circular(10), boxShadow: const [BoxShadow(color: Color(0x44000000), blurRadius: 18)]),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: BattleMapPainter(defenders, invaders, wave, elapsed, hero.name, paused))),
          Positioned(left: 9, top: 9, child: tag('작전 ' + wave.toString().padLeft(2, '0'), cyan)),
          Positioned(right: 9, top: 9, child: tag('적 ' + invaders.length.toString() + '  ·  처치 ' + kills.toString(), const Color(0xFFD1D7D9))),
          Positioned(left: 9, bottom: 9, child: tag('아군 이동 구역', const Color(0xFF8CC5A5))),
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
              Text('12시 고정 영웅  ·  ' + hero.race.label, style: const TextStyle(fontSize: 9, color: Color(0xFFADB7BC))),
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
            Text(defenders.length.toString() + ' / 8', style: const TextStyle(color: Color(0xFF9BA5AA), fontSize: 10)),
            const Spacer(),
            const Text('영웅은 뽑기에 포함되지 않음', style: TextStyle(fontSize: 9, color: Color(0xFF9BA5AA))),
          ]),
          const SizedBox(height: 8),
          if (defenders.isEmpty)
            Container(height: 54, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFF101519), borderRadius: BorderRadius.circular(5)),
              child: const Text('랜덤 소환으로 아군을 배치하세요', style: TextStyle(fontSize: 11, color: Color(0xFF8C969D))))
          else
            Wrap(spacing: 6, runSpacing: 6, children: defenders.asMap().entries.map((entry) {
              final u = entry.value;
              return Container(width: 78, padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                decoration: BoxDecoration(color: const Color(0xFF11171B), border: Border.all(color: u.rank.color.withValues(alpha: .7)), borderRadius: BorderRadius.circular(5)),
                child: Column(children: [
                  Text(u.symbol, style: TextStyle(fontSize: 20, color: u.rank.color)),
                  Text(u.rank.label, style: TextStyle(fontSize: 8, color: u.rank.color, fontWeight: FontWeight.w800)),
                  Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9)),
                  Text('공격 ' + u.damage.toString(), style: const TextStyle(fontSize: 8, color: Color(0xFFADB7BC))),
                ]),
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
            TextButton.icon(onPressed: lost || won ? restart : summon, icon: const Icon(Icons.casino_outlined, size: 17), label: const Text('랜덤 소환 · 20')),
          ]),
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
  BattleMapPainter(this.defenders, this.invaders, this.wave, this.elapsed, this.heroName, this.paused);
  final List<Defender> defenders;
  final List<Invader> invaders;
  final int wave;
  final double elapsed;
  final String heroName;
  final bool paused;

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
    drawUnit(canvas, heroAt, 12, const Color(0xFFE3C47C), '★', label: heroName, fixed: true);

    for (var i = 0; i < defenders.length; i++) {
      final u = defenders[i];
      final angle = elapsed * .16 + i * math.pi * 2 / math.max(1, defenders.length);
      final radius = size.width * (.115 + (i % 3) * .025);
      final p = center + Offset(math.cos(angle) * radius, math.sin(angle) * radius * .7);
      drawUnit(canvas, p, 9 + u.level.clamp(0, 6).toDouble(), u.rank.color, u.symbol);
    }

    for (final enemy in invaders) {
      final p = diamondPoint(center, rx * .88, ry * .88, enemy.progress % 1);
      final color = enemy.boss ? const Color(0xFFE07A62) : const Color(0xFFB95551);
      drawUnit(canvas, p, enemy.boss ? 13 : 8, color, enemy.boss ? '◆' : '✦');
      final barWidth = enemy.boss ? 30.0 : 20.0;
      final ratio = (enemy.totalHealth / enemy.maxTotal).clamp(0.0, 1.0).toDouble();
      final bar = Rect.fromCenter(center: p - const Offset(0, 13), width: barWidth, height: 3);
      canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(2)), Paint()..color = const Color(0xFF171A1C));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * ratio, bar.height), const Radius.circular(2)), Paint()..color = color);
    }

    final coreDot = center;
    canvas.drawCircle(coreDot, 8, Paint()..color = const Color(0xFF88928D)..style = PaintingStyle.stroke..strokeWidth = 2);
    canvas.drawCircle(coreDot, 2, Paint()..color = const Color(0xFFD4B16A));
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
