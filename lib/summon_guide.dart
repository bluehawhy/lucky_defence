part of 'main.dart';

Future<void> _showSummonGuide(BuildContext context, GameData game,
    {VoidCallback? onStart}) {
  final t = game.t;
  return showDialog<void>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 780),
        child: DefaultTabController(
          length: 2,
          child: frame(Column(children: [
            Row(children: [
              const SizedBox(width: 10),
              Expanded(child: TabBar(
                labelColor: amber,
                unselectedLabelColor: cream,
                indicatorColor: amber,
                indicatorSize: TabBarIndicatorSize.tab,
                labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                labelStyle: const TextStyle(fontFamily: 'DoHyeon', fontSize: 19),
                tabs: [
                  Tab(text: t('영웅  ${heroes.length}', 'Heroes  ${heroes.length}')),
                  Tab(text: t('유닛  ${allyPool.length}', 'Units  ${allyPool.length}')),
                ],
              )),
              IconButton(
                tooltip: t('닫기', 'Close'),
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close, color: cream),
              ),
            ]),
            Expanded(child: _FactionGuide(game)),
            if (onStart != null)
              SizedBox(height: 50, child: button(
                t('생존 전투 시작', 'Start battle'),
                () {
                  Navigator.pop(ctx);
                  onStart();
                },
                gold: true,
              )),
          ])),
        ),
      ),
    ),
  );
}

const _guideText = TextStyle(fontSize: 15, height: 1.38, color: cream);

class _FactionGuide extends StatefulWidget {
  const _FactionGuide(this.game);
  final GameData game;

  @override
  State<_FactionGuide> createState() => _FactionGuideState();
}

class _FactionGuideState extends State<_FactionGuide> {
  Faction selected = Faction.frontier;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return Column(children: [
      Row(children: [
        for (final faction in Faction.values)
          Expanded(child: Semantics(
            selected: selected == faction,
            child: press(faction.title(game), () {
              if (selected == faction) return;
              game.tap();
              setState(() => selected = faction);
            }, Container(
              height: 44,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 3),
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              decoration: BoxDecoration(
                color: selected == faction ? faction.accent : bg,
                border: Border.all(color: faction.accent),
                borderRadius: BorderRadius.circular(5),
              ),
              child: label(faction.title(game), 16, selected == faction ? bg : faction.accent),
            )),
          )),
      ]),
      Expanded(child: TabBarView(children: [
        _heroes(game),
        _UnitGuide(game, selected),
      ])),
    ]);
  }

  Widget _heroes(GameData game) {
    final t = game.t;
    final members = heroes.where((hero) => hero.faction == selected);
    return ListView(
      key: PageStorageKey<String>('heroes-${selected.name}'),
      primary: false,
      padding: const EdgeInsets.all(6),
      children: [
        Text(t('전투마다 무작위 영웅 한 명이 12시를 지킵니다. 영웅은 소환하거나 조합할 수 없습니다.',
            'One random hero guards the north each battle. Heroes cannot be summoned or merged.'),
            style: _guideText),
        const SizedBox(height: 12),
        Text(selected.chapter(game),
            style: TextStyle(color: selected.accent, fontSize: 20)),
        const SizedBox(height: 4),
        Text(selected.story(game), style: _guideText),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.menu_book, size: 19),
            label: Text(t('본편  ·  ${_campaignTitle(game)}',
                'Main story  ·  ${_campaignTitle(game)}')),
            onPressed: () {
              game.tap();
              popup(context, _campaignTitle(game), Text(
                _campaignStory(game).join('\n\n'),
                style: const TextStyle(color: cream, fontSize: 16, height: 1.55),
              ));
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(t('영웅을 누르면 이야기가 펼쳐집니다.', 'Tap a hero to read their story.'),
            style: const TextStyle(color: amber, fontSize: 14)),
        for (final hero in members)
          _GuideCard(
            game: game,
            spriteId: hero.spriteId,
            name: heroName(game, hero),
            accent: selected.accent,
            subtitle: heroAttackLabel(game, hero),
            description: ability(game, hero),
            details: [Text(_heroStory(game, hero), style: _guideText)],
          ),
        Text(t('일부 특수 능력은 아직 전투에 적용되지 않습니다.',
            'Some special abilities are not yet active in battle.'),
            style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}

class _UnitGuide extends StatelessWidget {
  const _UnitGuide(this.game, this.selected);
  final Faction selected;
  final GameData game;

  @override
  Widget build(BuildContext context) {
    final t = game.t;
    final units = allyPool.where((unit) => unit.faction == selected);
    return ListView(
      key: PageStorageKey<String>('units-${selected.name}'),
      primary: false,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      children: [
        Text(t('${selected.title(game)}  ·  유닛 ${units.length}종',
            '${selected.title(game)}  ·  ${units.length} units'),
            style: TextStyle(color: selected.accent, fontSize: 20)),
        Text(selected.chapter(game), style: const TextStyle(color: amber, fontSize: 16)),
        const SizedBox(height: 4),
        Text(t('모든 유닛은 초급부터 신화까지 등장합니다. 유닛을 누르면 등급별 모습과 능력치를 볼 수 있어요.',
            'Every unit appears from Common to Mythic. Tap to compare its looks and stats across ranks.'), style: _guideText),
        const SizedBox(height: 6),
        for (final unit in units) _unitCard(unit),
        const SizedBox(height: 12),
        Text(t('20골드로 유닛 한 기를 소환합니다. 종류와 등급이 같은 세 기를 조합하면 다음 등급에서 무작위로 한 기가 나옵니다. 신화 등급은 조합할 수 없습니다.',
            'Summon one unit for 20 gold. Merge three matching units of the same rank for a random unit one rank higher. Mythic units cannot merge.'),
            style: _guideText),
        ExpansionTile(
          key: const PageStorageKey<String>('summon-rates'),
          tilePadding: EdgeInsets.zero,
          title: Text(t('전체 동맹 소환 확률', 'All summon rates'), style: const TextStyle(color: amber)),
          children: [
            Text(t('등급을 먼저 뽑은 뒤 유닛 ${allyPool.length}종 중 하나를 같은 확률로 뽑습니다. 개별 확률은 소환 한 번 기준의 근삿값입니다.',
                'Rank is rolled first. Each of the ${allyPool.length} units is equally likely. Per-unit chances are rounded per summon.'),
                style: _guideText),
            for (final rank in Rank.values)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Expanded(child: Text('${rankName(game, rank)}  ${rank.chance}',
                      style: TextStyle(color: rank.color, fontSize: 16))),
                  Text('${t("각", "each")} ≈ ${rank.individualChance}', style: _guideText),
                ]),
              ),
          ],
        ),
        ExpansionTile(
          key: const PageStorageKey<String>('summon-damage'),
          tilePadding: EdgeInsets.zero,
          title: Text(t('피해 유형과 크기', 'Damage and size'), style: const TextStyle(color: amber)),
          children: [
            Text(t('보호막을 먼저 깎고, 남은 피해에서 방어력을 뺀 뒤 크기별 배율을 적용합니다. 관통형은 방어력을 무시합니다.',
                'Shields absorb damage first, then armor and size apply. Piercing bypasses armor.'),
                style: _guideText),
            const SizedBox(height: 6),
            sizeGuide(game),
            const SizedBox(height: 10),
          ],
        ),
      ],
    );
  }

  Widget _unitCard(AllySpec unit) {
    final story = _unitStories[unit.spriteId]!;
    final hero = heroes.firstWhere((h) => h.spriteId == story.heroId);
    return _GuideCard(
      game: game,
      spriteId: unit.spriteId,
      name: unit.label(game),
      accent: selected.accent,
      subtitle: groupName(game, unit.weapon),
      description: _unitRole(game, unit),
      details: [
        Row(children: [
          characterTile(game.character(hero.spriteId), side: 36),
          const SizedBox(width: 8),
          Expanded(child: Text(
            '${game.t("관련 영웅", "Related hero")}  ·  ${heroName(game, hero)}',
            style: TextStyle(color: selected.accent, fontSize: 16),
          )),
        ]),
        const SizedBox(height: 6),
        Text(game.t(story.ko, story.en), style: _guideText),
        const Divider(),
        Text(game.t('무기 강화는 이 전투에서 같은 계열의 모든 등급에 적용됩니다.',
            'Weapon upgrades apply to all ranks in this weapon group for this battle.'),
            style: _guideText),
        for (final rank in Rank.values) _rankDetails(unit, rank),
      ],
    );
  }

  Widget _rankDetails(AllySpec unit, Rank rank) {
    final attack = unit.attackAt(rank);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        _rankPortrait(game, unit, rank, side: 52),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${rankName(game, rank)}  ·  ≈ ${rank.individualChance}',
              style: TextStyle(fontSize: 16, color: rank.color)),
          Text('${attack.label(game)}  ·  ${game.t("타격당 강화", "Upgrade per hit")} +${attack.bonus}',
              style: _guideText),
        ])),
      ]),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({
    required this.game,
    required this.spriteId,
    required this.name,
    required this.accent,
    required this.subtitle,
    required this.description,
    required this.details,
  });

  final GameData game;
  final String spriteId, name, subtitle, description;
  final Color accent;
  final List<Widget> details;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 5),
    decoration: BoxDecoration(
      color: bg,
      border: Border(left: BorderSide(color: accent, width: 3)),
    ),
    child: ExpansionTile(
      key: PageStorageKey<String>(spriteId),
      iconColor: accent,
      collapsedIconColor: accent,
      tilePadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          characterTile(game.character(spriteId), side: 46),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: TextStyle(color: accent, fontSize: 18)),
            Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 14)),
          ])),
        ]),
        const SizedBox(height: 4),
        Text(description, style: _guideText),
      ]),
      children: [const Divider(), ...details],
    ),
  );
}
