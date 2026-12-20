import 'dart:math' as math;

enum EnemySize { small, medium, large }

enum DamageType {
  normal,
  concussive,
  explosive,
  piercing;

  double multiplier(EnemySize size) => switch (this) {
        normal || piercing => 1.0,
        concussive => const [1.0, .5, .25][size.index],
        explosive => const [.5, .75, 1.0][size.index],
      };
}

class Attack {
  const Attack(this.base, this.bonus, this.type, this.frames, {this.hits = 1});
  final int base, bonus, frames, hits;
  final DamageType type;
  int perHit(int upgrades) => base + bonus * upgrades;
}

// Keep fractional cooldown between simulation ticks. Idle time never banks shots.
class AttackClock {
  double _remaining = 0;
  int advance(Attack attack, double seconds, {required bool inRange}) {
    _remaining -= seconds * 24;
    if (!inRange) {
      _remaining = math.max(0.0, _remaining);
      return 0;
    }
    var shots = 0;
    while (_remaining < 0) {
      _remaining += attack.frames;
      shots++;
    }
    return shots;
  }
}

class EnemySpec {
  const EnemySpec(this.name, this.hp, this.shield, this.armor, this.size,
      {this.boss = false});
  final String name;
  final int hp, shield, armor;
  final EnemySize size;
  final bool boss;
}

class Invader {
  Invader(this.spec)
      : hp = spec.hp.toDouble(),
        shield = spec.shield.toDouble();
  final EnemySpec spec;
  double hp, shield;
  double progress = 0;
  double get maxHp => spec.hp.toDouble();
  double get maxShield => spec.shield.toDouble();
  bool get boss => spec.boss;
  double get step => boss ? .005 : .009;

  void hit(Attack attack, int upgrades) {
    final raw = attack.perHit(upgrades).toDouble();
    for (var i = 0; i < attack.hits && hp > 0; i++) {
      // Shields absorb at full value. Only overflow meets armour and size.
      final absorbed = math.min(shield, raw);
      shield -= absorbed;
      final armour = attack.type == DamageType.piercing ? 0 : spec.armor;
      final net = math.max(0.0, raw - absorbed - armour);
      final damage = net * attack.type.multiplier(spec.size);
      final applied = absorbed > 0 ? damage : math.max(.5, damage);
      hp = math.max(0.0, hp - applied);
    }
  }
}

// See docs/combat-stats.md for the source IDs and conversion rules.
const roundSpecs = <EnemySpec>[
  EnemySpec('먼지 척후병', 10, 0, 0, EnemySize.small),
  EnemySpec('화염 돌격수', 30, 0, 0, EnemySize.small),
  EnemySpec('수리 요정', 80, 0, 0, EnemySize.small),
  EnemySpec('망령 사수', 140, 0, 0, EnemySize.small),
  EnemySpec('폐허 거수', 1000, 0, 1, EnemySize.large, boss: true),
  EnemySpec('가시벌레', 230, 0, 1, EnemySize.small),
  EnemySpec('포자 사수', 260, 0, 1, EnemySize.medium),
  EnemySpec('굴굴이', 300, 0, 1, EnemySize.medium),
  EnemySpec('철갑 멧돼지', 400, 0, 1, EnemySize.large),
  EnemySpec('군락 수호핵', 3000, 0, 3, EnemySize.small, boss: true),
  EnemySpec('별무리 검객', 600, 100, 2, EnemySize.small),
  EnemySpec('수정 창병', 580, 200, 3, EnemySize.large),
  EnemySpec('공명술사', 800, 300, 3, EnemySize.small),
  EnemySpec('그림자 칼날', 800, 400, 4, EnemySize.small),
  EnemySpec('수정 관문', 5000, 3000, 5, EnemySize.large, boss: true),
  EnemySpec('잔해 질주차', 1000, 100, 5, EnemySize.medium),
  EnemySpec('철갑 보행기', 1500, 100, 6, EnemySize.large),
  EnemySpec('포격 거인', 1800, 100, 8, EnemySize.large),
  EnemySpec('톱니 지뢰', 1700, 100, 9, EnemySize.small),
  EnemySpec('용광로 괴수', 9999, 9999, 10, EnemySize.large, boss: true),
  EnemySpec('공허 나방', 3000, 100, 10, EnemySize.small),
  EnemySpec('황혼 맹수', 4000, 100, 15, EnemySize.large),
  EnemySpec('파편 요정', 1000, 100, 255, EnemySize.small),
  EnemySpec('열기 먹보', 3800, 100, 16, EnemySize.large),
  EnemySpec('부유 군락', 100, 30000, 255, EnemySize.large, boss: true),
  EnemySpec('수송 드론', 3500, 2500, 20, EnemySize.large),
  EnemySpec('감시등', 4000, 3000, 20, EnemySize.small),
  EnemySpec('굴착 괴수', 6000, 6000, 24, EnemySize.large),
  EnemySpec('중력 구슬', 100, 9999, 255, EnemySize.large),
  EnemySpec('방벽 기사', 100, 65000, 255, EnemySize.large, boss: true),
  EnemySpec('돌격선', 9999, 9999, 25, EnemySize.large),
  EnemySpec('유리날개', 10000, 10000, 28, EnemySize.small),
  EnemySpec('파동 탐지기', 6000, 6000, 255, EnemySize.large),
  EnemySpec('폭풍 순양함', 15000, 10000, 30, EnemySize.large),
  EnemySpec('상공 성채', 80000, 30000, 30, EnemySize.large, boss: true),
  EnemySpec('잔영 꼬마', 16000, 10000, 32, EnemySize.small),
  EnemySpec('군락 여왕', 16500, 12000, 34, EnemySize.medium),
  EnemySpec('수정 알', 10000, 10000, 255, EnemySize.small),
  EnemySpec('애벌레 괴물', 20000, 20000, 35, EnemySize.small),
  EnemySpec('심층 군주', 100000, 40000, 50, EnemySize.large, boss: true),
  EnemySpec('유성 기수', 25000, 30000, 40, EnemySize.large),
  EnemySpec('분광 방패', 35000, 20000, 40, EnemySize.small),
  EnemySpec('공간 비틀이', 30000, 10000, 255, EnemySize.large),
  EnemySpec('유성 운반체', 40000, 20000, 45, EnemySize.large),
  EnemySpec('균열문', 200000, 65000, 60, EnemySize.large, boss: true),
  EnemySpec('바위껍질 파수꾼', 50000, 12000, 50, EnemySize.small),
  EnemySpec('메마른 사냥꾼', 60000, 20000, 50, EnemySize.small),
  EnemySpec('눈바위 거수', 65000, 10000, 255, EnemySize.small),
  EnemySpec('바람깃새', 75000, 30000, 50, EnemySize.medium),
  EnemySpec('고대 침묵자', 600000, 65000, 100, EnemySize.medium, boss: true),
];

enum Rank {
  common('초급', 'Common', 45000, {
    'S02': Attack(2, 2, DamageType.concussive, 22, hits: 2),
    'S05': Attack(2, 2, DamageType.normal, 22),
    'S03': Attack(2, 2, DamageType.explosive, 22, hits: 2),
    'S08': Attack(2, 2, DamageType.piercing, 30),
    'S11': Attack(2, 2, DamageType.normal, 16),
  }),
  normal('일반', 'Normal', 28920, {
    'S01': Attack(6, 6, DamageType.concussive, 15),
    'S06': Attack(3, 3, DamageType.normal, 15),
    'S04': Attack(7, 7, DamageType.explosive, 22),
    'S07': Attack(5, 5, DamageType.piercing, 30),
    'S12': Attack(4, 4, DamageType.piercing, 18),
  }),
  rare('희귀', 'Rare', 16920, {
    'S01': Attack(12, 12, DamageType.concussive, 15),
    'S08': Attack(7, 7, DamageType.normal, 15),
    'S03': Attack(13, 13, DamageType.explosive, 22),
    'S09': Attack(8, 8, DamageType.piercing, 22),
    'S13': Attack(14, 14, DamageType.explosive, 22),
  }),
  unique('특수', 'Unique', 5500, {
    'S07': Attack(14, 14, DamageType.concussive, 22, hits: 2),
    'S05': Attack(14, 14, DamageType.normal, 15),
    'S10': Attack(12, 12, DamageType.explosive, 15, hits: 2),
    'S04': Attack(21, 21, DamageType.piercing, 30),
    'S14': Attack(19, 19, DamageType.normal, 23),
  }),
  hidden('비밀', 'Hidden', 1200, {
    'S07': Attack(36, 36, DamageType.concussive, 10),
    'S06': Attack(43, 43, DamageType.normal, 15),
    'S03': Attack(40, 40, DamageType.explosive, 15),
    'S02': Attack(42, 42, DamageType.piercing, 30),
    'S11': Attack(38, 38, DamageType.normal, 14),
  }),
  epic('영웅', 'Epic', 2400, {
    'S09': Attack(50, 50, DamageType.concussive, 8, hits: 2),
    'S08': Attack(70, 70, DamageType.normal, 15),
    'S04': Attack(58, 58, DamageType.explosive, 9),
    'S10': Attack(74, 74, DamageType.piercing, 22),
    'S12': Attack(40, 40, DamageType.piercing, 12),
  }),
  legendary('전설', 'Legendary', 52, {
    'S09': Attack(115, 115, DamageType.concussive, 8),
    'S05': Attack(110, 110, DamageType.normal, 15),
    'S10': Attack(48, 48, DamageType.explosive, 15),
    'S06': Attack(58, 58, DamageType.piercing, 8),
    'S13': Attack(96, 96, DamageType.explosive, 20),
  }),
  mythic('신화', 'Mythic', 8, {
    'S07': Attack(150, 150, DamageType.concussive, 8),
    'S06': Attack(130, 130, DamageType.normal, 13),
    'S03': Attack(140, 140, DamageType.explosive, 8),
    'S08': Attack(380, 380, DamageType.piercing, 45),
    'S14': Attack(138, 138, DamageType.normal, 16),
  });

  const Rank(this.label, this.englishLabel, this.weight, this.attacks);
  final String label, englishLabel;
  final int weight;
  final Map<String, Attack> attacks;

  String get chance => _percent(weight);
  String get individualChance => _percent(weight / attacks.length);
  static String _percent(num weight) =>
      '${(weight / 1000).toStringAsFixed(5).replaceFirst(RegExp(r'\.?0+$'), '')}%';

  static Rank roll(math.Random random) {
    var roll = random.nextInt(100000);
    for (final rank in values) {
      if (roll < rank.weight) return rank;
      roll -= rank.weight;
    }
    throw StateError('Incomplete summon weights');
  }
}

const heroAttacks = <String, Attack>{
  'H01': Attack(6, 18, DamageType.concussive, 8),
  'H06': Attack(5, 15, DamageType.normal, 10),
  'H07': Attack(10, 30, DamageType.piercing, 30),
  'H10': Attack(1, 6, DamageType.normal, 8),
  'H15': Attack(5, 15, DamageType.concussive, 6),
  'H18': Attack(8, 40, DamageType.explosive, 15),
};
