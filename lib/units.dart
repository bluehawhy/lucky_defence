part of 'main.dart';

extension RankInfo on Rank {
  Color get color => const [
    Color(0xFFAEB8BD), Color(0xFF9CEA79), Color(0xFF70C9E0), Color(0xFF6688EF),
    Color(0xFFE27DBB), Color(0xFFB89BDA), Color(0xFFD8B66E), Color(0xFFFF754D),
  ][index];

  String get individualChance => chancePerUnit(allyPool.length);
}

extension SizeLabel on EnemySize {
  String label(GameData game) => game.t(
    const ['소형','중형','대형'][index], const ['Small','Medium','Large'][index]);
}

extension TypeLabel on DamageType {
  String label(GameData game) => game.t(
      const ['표준형', '제압형', '파쇄형', '관통형'][index],
      const ['Normal', 'Concussive', 'Explosive', 'Piercing'][index]);
}

extension AttackLabel on Attack {
  String label(GameData game, {int upgrades = 0}) {
    final kind = type.label(game);
    final count = hits > 1 ? ' ×$hits' : '';
    return '$kind ${perHit(upgrades)}$count';
  }
}

String heroAttackLabel(GameData game, Hero hero) =>
    hero.attack?.label(game) ?? game.t('직접 공격 없음', 'No direct attack');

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
  drifterGuns, drifterBlade, drifterAir,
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
        WeaponGroup.drifterGuns => '유랑단 화기',
        WeaponGroup.drifterBlade => '유랑단 단검',
        WeaponGroup.drifterAir => '유랑단 비행 무기',
      };
  int costAt(int level) => 25 + 5 * level;
}

class Hero {
  const Hero(this.spriteId, this.name, this.faction, this.ability, {
    this.startGold = 0,
    this.weaponBonus = 0,
    this.allFactions = false,
    this.bonusRequirement,
    this.recruitReward,
    this.waveReward,
  });
  final String spriteId, name;
  final Faction faction;
  final String ability;
  Attack? get attack => heroAttacks[spriteId];
  final int startGold, weaponBonus;
  final bool allFactions;
  final ({String spriteId, int count})? bonusRequirement;
  final ({String spriteId, int every, int copies, int gold})? recruitReward;
  final ({String spriteId, int percent})? waveReward;

  int activeWeaponBonus(List<Defender> allies) {
    final requirement = bonusRequirement;
    if (requirement != null &&
        allies.where((unit) => unit.type.spriteId == requirement.spriteId).length < requirement.count) {
      return 0;
    }
    return weaponBonus;
  }
}

const List<Hero> heroes = [
  Hero('H01', '철갑 대장 로크', Faction.frontier, '미적용 · 개척단 보병 무기 강화, 개척 사수 12기 보유 시 200골드 지급'),
  Hero('H02', '별무리 검객 루나', Faction.crystal, '수정회 기본 공업 4단계',
      weaponBonus: 4),
  Hero('H03', '포자 사제 모아', Faction.colony, '균사 군락 기본 공업 3단계, 시작 골드 +30', startGold: 30,
      weaponBonus: 3),
  Hero('H04', '황무지 지휘관 바론', Faction.frontier, '미적용 · 특수 출현 확률 감소, 비밀 이상 확률 2배'),
  Hero('H05', '고철술사 토토', Faction.drifters, '유랑단 기본 공업 4단계, 시작 골드 +10', startGold: 10,
      weaponBonus: 4),
  Hero('H06', '바위 거인 그론', Faction.colony, '가시 추적자를 얻을 때마다 초급 가시 추적자 1기가 추가로 합류합니다. 추가 지급은 획득 횟수에서 제외됩니다.',
      recruitReward: (spriteId: 'S05', every: 1, copies: 1, gold: 0)),
  Hero('H07', '틈새 검객 시프', Faction.drifters, '미적용 · 유랑단 무기 강화, 균사 군락·수정회 조합 효과'),
  Hero('H08', '수정 방패 아르카', Faction.crystal, '수정회 기본 공업 3단계, 시작 골드 +30', startGold: 30,
      weaponBonus: 3),
  Hero('H09', '개척 장군 베르크', Faction.frontier, '개척단 기본 공업 3단계, 시작 골드 +30', startGold: 30,
      weaponBonus: 3),
  Hero('H10', '잠복 사냥꾼 니아', Faction.colony, '미적용 · 초급·일반 등장 확률 변경'),
  Hero('H11', '추적자 키오', Faction.colony, '잠복 사냥꾼을 얻을 때마다 20골드를 받습니다. 등급은 무관합니다.',
      recruitReward: (spriteId: 'S15', every: 1, copies: 0, gold: 20)),
  Hero('H12', '균열 군주 노바', Faction.drifters, '모든 유닛 기본 공업 2단계, 시작 골드 +50', startGold: 50,
      weaponBonus: 2, allFactions: true),
  Hero('H13', '광휘술사 세라', Faction.crystal, '미적용 · 수정 돌격수 획득 시 골드 25'),
  Hero('H14', '군락 심장 오르크', Faction.colony, '균사 군락 기본 공업 5단계',
      weaponBonus: 5),
  Hero('H15', '포격수 드락', Faction.frontier, '화염 방패병을 4기 얻을 때마다 초급 화염 방패병 2기가 합류합니다. 등급은 무관하며 추가 지급은 다음 횟수에서 제외됩니다.',
      recruitReward: (spriteId: 'S02', every: 4, copies: 2, gold: 0)),
  Hero('H16', '기계공 리벳', Faction.frontier, '미적용 · 공격 주기마다 적을 지정해 잠금'),
  Hero('H17', '안개 여왕 이리스', Faction.crystal, '첫 웨이브부터 매 웨이브가 시작될 때 8% 확률로 초급 수정 사수 1기가 합류합니다.',
      waveReward: (spriteId: 'S04', percent: 8)),
  Hero('H18', '그림자 추적자 제로', Faction.crystal, '소환·조합·보스 보상으로 수정 돌격수를 4기 얻을 때마다 초급 수정 돌격수 2기가 합류합니다. 등급은 무관하며, 60기를 넘어도 지급됩니다. 제로가 준 2기는 다음 횟수에 포함되지 않습니다.',
      recruitReward: (spriteId: 'S03', every: 4, copies: 2, gold: 0)),
  Hero('H19', '포자 여왕 베라', Faction.colony, '미적용 · 포자 속박 자동 사용. 가시 추적자 획득 시 골드 15'),
  Hero('H20', '유랑 상인 핀', Faction.drifters, '미적용 · 등급별 유닛 종류를 모두 모으면 골드 70'),
  Hero('H21', '철갑 사수 레이', Faction.crystal, '수정 사수 12기 이상 보유 중 수정회 공업 +3. 수정 돌격수 교체는 미적용.',
      weaponBonus: 3, bonusRequirement: (spriteId: 'S04', count: 12)),
  Hero('H22', '황혼 저격수 케일', Faction.colony, '미적용 · 적 처치 시 7% 확률로 골드 보상 3배'),
];

class Defender {
  Defender(this.type, this.rank, {required this.position});
  final AllySpec type;
  final Rank rank;
  WeaponGroup get weapon => type.weapon;
  Faction get faction => type.faction;
  Offset position;
  final clock = AttackClock();
  late final Attack attack = type.attackAt(rank);
  double get range => switch (weapon) {
        WeaponGroup.frontierRifle => .38,
        WeaponGroup.frontierHeavy => .43,
        WeaponGroup.frontierAir => .49,
        WeaponGroup.colonyClaw => .25,
        WeaponGroup.colonySpore => .39,
        WeaponGroup.colonyWing => .48,
        WeaponGroup.crystalGround => .32,
        WeaponGroup.crystalAir => .48,
        WeaponGroup.drifterGuns => .40,
        WeaponGroup.drifterBlade => .26,
        WeaponGroup.drifterAir => .48,
      };
}

class AllySpec {
  const AllySpec(this.spriteId, this.name, this.englishName, this.weapon, this.faction,
      this.damageType, this.frames, this.power, {this.hits = 1});

  final String spriteId, name, englishName;
  final WeaponGroup weapon;
  final Faction faction;

  final DamageType damageType;
  final int frames, hits;
  // Per-hit damage and upgrade gain in Rank.values order, common to mythic.
  final List<int> power;

  Attack attackAt(Rank rank) {
    final base = power[rank.index];
    return Attack(base, base, damageType, frames, hits: hits);
  }

  String label(GameData game) => game.t(name, englishName);
}

const allyPool = <AllySpec>[
  AllySpec('S01', '개척 사수', 'Frontier Scout', WeaponGroup.frontierRifle, Faction.frontier,
      DamageType.concussive, 15, [2, 6, 12, 24, 52, 90, 145, 220]),
  AllySpec('S02', '화염 방패병', 'Flame Guard', WeaponGroup.frontierRifle, Faction.frontier,
      DamageType.concussive, 22, [2, 4, 8, 17, 36, 65, 106, 165], hits: 2),
  AllySpec('S03', '수정 돌격수', 'Crystal Lancer', WeaponGroup.crystalGround, Faction.crystal,
      DamageType.explosive, 22, [2, 4, 7, 14, 30, 52, 86, 132], hits: 2),
  AllySpec('S04', '수정 사수', 'Crystal Archer', WeaponGroup.crystalGround, Faction.crystal,
      DamageType.explosive, 18, [3, 6, 11, 23, 45, 82, 136, 215]),
  AllySpec('S05', '가시 추적자', 'Thorn Hunter', WeaponGroup.colonyClaw, Faction.colony,
      DamageType.normal, 12, [2, 4, 7, 14, 30, 56, 95, 150]),
  AllySpec('S06', '포자 투척수', 'Spore Slinger', WeaponGroup.colonySpore, Faction.colony,
      DamageType.normal, 15, [2, 3, 7, 14, 38, 70, 110, 170]),
  AllySpec('S07', '강철 수호기', 'Iron Warden', WeaponGroup.frontierHeavy, Faction.frontier,
      DamageType.concussive, 10, [2, 4, 8, 16, 36, 64, 105, 150]),
  AllySpec('S08', '유영 날개', 'Moonwing', WeaponGroup.colonyWing, Faction.colony,
      DamageType.piercing, 45, [4, 8, 16, 35, 78, 145, 245, 380]),
  AllySpec('S09', '하늘 정찰대', 'Sky Scout', WeaponGroup.frontierAir, Faction.frontier,
      DamageType.concussive, 12, [1, 2, 4, 9, 20, 36, 58, 92], hits: 2),
  AllySpec('S10', '수정 날개', 'Crystal Wing', WeaponGroup.crystalAir, Faction.crystal,
      DamageType.explosive, 15, [1, 2, 4, 10, 19, 35, 58, 90], hits: 2),
  AllySpec('S11', '고철 총잡이', 'Scrap Gunslinger', WeaponGroup.drifterGuns, Faction.drifters,
      DamageType.normal, 16, [2, 4, 8, 16, 38, 68, 112, 175]),
  AllySpec('S12', '균열 암살자', 'Rift Assassin', WeaponGroup.drifterBlade, Faction.drifters,
      DamageType.piercing, 18, [2, 4, 8, 17, 36, 68, 112, 175]),
  AllySpec('S13', '황야 폭격수', 'Wasteland Bomber', WeaponGroup.drifterGuns, Faction.drifters,
      DamageType.explosive, 22, [3, 7, 14, 28, 56, 96, 164, 254]),
  AllySpec('S14', '유랑 비행선', 'Drifter Airship', WeaponGroup.drifterAir, Faction.drifters,
      DamageType.normal, 23, [3, 6, 11, 22, 51, 91, 148, 235]),
  AllySpec('S15', '잠복 사냥꾼', 'Burrow Hunter', WeaponGroup.colonyClaw, Faction.colony,
      DamageType.piercing, 20, [2, 5, 10, 20, 45, 80, 135, 210]),
];

String rankName(GameData game, Rank rank) =>
  game.t(rank.label,rank.englishLabel);

String groupName(GameData game,WeaponGroup group) => game.t(group.label,const [
  'Frontier rifles','Frontier heavy','Frontier flight','Colony claws',
  'Colony spores','Colony wings','Crystal ground','Crystal flight',
  'Drifter firearms','Drifter daggers','Drifter flight',
][group.index]);

String heroName(GameData game,Hero hero) => game.t(hero.name,const [
  'Captain Rok','Starlit Luna','Spore Priest Moa','Commander Baron','Tinker Toto',
  'Stone Giant Gron','Riftblade Sif','Crystal Arka','General Berg','Hunter Nia',
  'Tracker Kio','Rift Lord Nova','Radiant Sera','Colony Heart Ork','Gunner Drak',
  'Mechanic Rivet','Mist Queen Iris','Shade Zero','Spore Queen Vera',
  'Trader Finn','Armored Ray','Dusk Ranger Kale',
][heroes.indexOf(hero)]);

String ability(GameData game,Hero hero) => game.t(hero.ability,const [
  'Inactive · Frontier infantry bonus. Gain 200 gold with 12 scouts.',
  'Crystal upgrades start at level 4.',
  'Colony upgrades start at level 3. Start with 30 extra gold.',
  'Inactive · Fewer unique drops, double chance for hidden drops or better.',
  'Drifter upgrades start at level 4. Start with 10 extra gold.',
  'Each Thorn Hunter you recruit brings 1 extra Common Thorn Hunter. Bonus units do not trigger another reward.',
  'Inactive · Drifter bonus and Colony / Crystal synergy.',
  'Crystal upgrades start at level 3. Start with 30 extra gold.',
  'Frontier upgrades start at level 3. Start with 30 extra gold.',
  'Inactive · Changes common and normal drop chances.',
  'Gain 20 gold for each Burrow Hunter you recruit, regardless of rank.',
  'All upgrades start at level 2. Start with 50 extra gold.',
  'Inactive · Gain 25 gold when recruiting a crystal lancer.',
  'Colony upgrades start at level 5.',
  'Every 4 Flame Guards you recruit grant 2 Common Flame Guards. All ranks count. Bonus units do not count toward the next reward.',
  'Inactive · Locks a target each attack cycle.',
  'At the start of each wave, including the first, there is an 8% chance to recruit 1 Common Crystal Archer.',
  'Every 4 Crystal Lancers gained from summons, merges or boss rewards grant 2 Common Crystal Lancers, even above the 60-unit limit. All ranks count. The 2 bonus units do not count toward the next reward.',
  'Inactive · Automatic spore bind. Gain 15 gold for each thorn hunter.',
  'Inactive · Gain 70 gold for collecting every type in a rank.',
  'Crystal upgrades +3 while you have 12 or more Crystal Archers. Lancer replacement is inactive.',
  'Inactive · 7% chance to earn triple gold for a kill.',
][heroes.indexOf(hero)]);

