part of 'main.dart';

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
  int costAt(int level) => 25 + 5 * level;
}

class Hero {
  const Hero(this.spriteId, this.name, this.faction, this.ability, {this.attacks = false, this.startGold = 0});
  final String spriteId, name;
  final Faction faction;
  final String ability;
  final bool attacks;
  final int startGold;
}

const List<Hero> heroes = [
  Hero('H01', '철갑 대장 로크', Faction.frontier, '개척단 보병 무기 공업 적용. 개척 사수 12기 보유 시 골드 200', attacks: true),
  Hero('H02', '별무리 검객 루나', Faction.crystal, '수정회 기본 공업 4단계'),
  Hero('H03', '포자 사제 모아', Faction.colony, '균사 군락 기본 공업 3단계, 시작 골드 +30', startGold: 30),
  Hero('H04', '황무지 지휘관 바론', Faction.frontier, '희귀 출현 확률 감소, 비밀 등급 이상 확률 2배'),
  Hero('H05', '고철술사 토토', Faction.drifters, '유랑단 기본 공업 4단계, 시작 골드 +10', startGold: 10),
  Hero('H06', '바위 거인 그론', Faction.colony, '군락 공업 적용. 바위 거인 보유 시 1기 추가', attacks: true),
  Hero('H07', '틈새 검객 시프', Faction.drifters, '유랑단 공업 적용. 군락·수정회 조합 효과', attacks: true),
  Hero('H08', '수정 방패 아르카', Faction.crystal, '수정회 기본 공업 3단계, 시작 골드 +30', startGold: 30),
  Hero('H09', '개척 장군 베르크', Faction.frontier, '개척단 기본 공업 3단계, 시작 골드 +30', startGold: 30),
  Hero('H10', '잠복 사냥꾼 니아', Faction.colony, '일반·희귀 등장 확률 변경', attacks: true),
  Hero('H11', '추적자 키오', Faction.colony, '잠복 사냥꾼 획득 시 골드 20'),
  Hero('H12', '균열 군주 노바', Faction.drifters, '모든 유닛 기본 공업 2단계, 시작 골드 +50', startGold: 50),
  Hero('H13', '광휘술사 세라', Faction.crystal, '수정 돌격수 획득 시 골드 25'),
  Hero('H14', '군락 심장 오르크', Faction.colony, '균사 군락 기본 공업 5단계'),
  Hero('H15', '포격수 드락', Faction.frontier, '개척단 공업 적용. 포격수 4기 보유 시 2기 추가', attacks: true),
  Hero('H16', '기계공 리벳', Faction.frontier, '공격 주기마다 적을 지정해 잠금', attacks: true),
  Hero('H17', '안개 여왕 이리스', Faction.crystal, '라운드 시작 시 8% 확률로 그림자 검객 획득'),
  Hero('H18', '그림자 추적자 제로', Faction.crystal, '수정회 공업 적용. 그림자 검객 4기 보유 시 2기 추가', attacks: true),
  Hero('H19', '포자 여왕 베라', Faction.colony, '포자 속박 자동 사용. 가시 추적자 획득 시 골드 15', attacks: true),
  Hero('H20', '유랑 상인 핀', Faction.drifters, '등급별 유닛 종류를 모두 모으면 골드 70'),
  Hero('H21', '철갑 사수 레이', Faction.crystal, '수정 돌격수를 수정 사수로 교체. 수정 사수 12기 보유 시 수정회 공업 +3'),
  Hero('H22', '황혼 저격수 케일', Faction.colony, '적 처치 시 7% 확률로 골드 보상 3배', attacks: true),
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
  Defender(this.type, this.rank, {required this.position});
  final AllySpec type;
  final Rank rank;
  WeaponGroup get weapon => type.weapon;
  Faction get faction => type.faction;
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
  Invader(this.spec) : hp = spec.hp * 10.0, shield = spec.shield * 10.0;
  final EnemySpec spec;
  double hp, shield;
  double progress = 0;
  double get maxHp => spec.hp * 10.0;
  double get maxShield => spec.shield * 10.0;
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

class AllySpec {
  const AllySpec(this.spriteId, this.name, this.englishName, this.weapon, this.faction);

  final String spriteId, name, englishName;
  final WeaponGroup weapon;
  final Faction faction;

  String label(GameData game) => game.t(name, englishName);
}

const allyPool = <AllySpec>[
  AllySpec('S01', '개척 사수', 'Frontier Scout', WeaponGroup.frontierRifle, Faction.frontier),
  AllySpec('S02', '화염 방패병', 'Flame Guard', WeaponGroup.frontierRifle, Faction.frontier),
  AllySpec('S03', '수정 돌격수', 'Crystal Lancer', WeaponGroup.crystalGround, Faction.crystal),
  AllySpec('S04', '수정 사수', 'Crystal Archer', WeaponGroup.crystalGround, Faction.crystal),
  AllySpec('S05', '가시 추적자', 'Thorn Hunter', WeaponGroup.colonyClaw, Faction.colony),
  AllySpec('S06', '포자 투척수', 'Spore Slinger', WeaponGroup.colonySpore, Faction.colony),
  AllySpec('S07', '강철 수호기', 'Iron Warden', WeaponGroup.frontierHeavy, Faction.frontier),
  AllySpec('S08', '유영 날개', 'Moonwing', WeaponGroup.colonyWing, Faction.colony),
  AllySpec('S09', '하늘 정찰대', 'Sky Scout', WeaponGroup.frontierAir, Faction.frontier),
  AllySpec('S10', '수정 날개', 'Crystal Wing', WeaponGroup.crystalAir, Faction.crystal),
];

String rankName(GameData game, Rank rank) =>
  game.t(rank.label,const ['Common','Rare','Elite','Legendary'][rank.index]);

String groupName(GameData game,WeaponGroup group) => game.t(group.label,const [
  'Frontier rifles','Frontier heavy','Frontier flight','Colony claws',
  'Colony spores','Colony wings','Crystal ground','Crystal flight',
][group.index]);

String heroName(GameData game,Hero hero) => game.t(hero.name,const [
  'Captain Rok','Starlit Luna','Spore Priest Moa','Commander Baron','Tinker Toto',
  'Stone Giant Gron','Riftblade Sif','Crystal Arka','General Berg','Hunter Nia',
  'Tracker Kio','Rift Lord Nova','Radiant Sera','Colony Heart Ork','Gunner Drak',
  'Mechanic Rivet','Mist Queen Iris','Shade Zero','Spore Queen Vera',
  'Trader Finn','Armored Ray','Dusk Ranger Kale',
][heroes.indexOf(hero)]);

String ability(GameData game,Hero hero) => game.t(hero.ability,const [
  'Frontier infantry bonus. Gain 200 gold with 12 scouts.',
  'Crystal upgrades start at level 4.',
  'Colony upgrades start at level 3. Start with 30 extra gold.',
  'Fewer rare drops, double chance for secret drops or better.',
  'Drifter upgrades start at level 4. Start with 10 extra gold.',
  'Colony bonus. Gain one extra stone giant when owned.',
  'Drifter bonus and Colony / Crystal synergy.',
  'Crystal upgrades start at level 3. Start with 30 extra gold.',
  'Frontier upgrades start at level 3. Start with 30 extra gold.',
  'Changes common and rare drop chances.',
  'Gain 20 gold when recruiting a hunter.',
  'All upgrades start at level 2. Start with 50 extra gold.',
  'Gain 25 gold when recruiting a crystal lancer.',
  'Colony upgrades start at level 5.',
  'Frontier bonus. Gain two extra gunners with four gunners.',
  'Locks a target each attack cycle.',
  '8% chance to recruit a shadow blade each wave.',
  'Crystal bonus. Gain two extra shadow blades with four blades.',
  'Automatic spore bind. Gain 15 gold for each thorn hunter.',
  'Gain 70 gold for collecting every type in a rank.',
  'Replace lancers with archers. Twelve archers grant three Crystal upgrades.',
  '7% chance to earn triple gold for a kill.',
][heroes.indexOf(hero)]);

