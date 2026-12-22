part of 'main.dart';

Future<void> _enterBattle(BuildContext context, GameData game, {bool retry = false}) async {
  final navigator = Navigator.of(context);
  if (ModalRoute.of(context)?.isCurrent != true) return;
  final loading = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator(color: amber)),
    ),
  );
  // Cover both start buttons while the account debit is in progress.
  if (game.session.linked) navigator.push(loading);
  String? error;
  try {
    await game.useEnergy();
  } catch (e) {
    error = e is String ? e : game.t('행동력을 확인하지 못했어요. 연결 상태를 확인해 주세요.',
        'Unable to check energy. Check your connection.');
  } finally {
    if (navigator.mounted && loading.isActive) navigator.removeRoute(loading);
  }
  if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
  if (error != null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
    return;
  }
  if (!retry) game.tap();
  final route = MaterialPageRoute<void>(builder: (_) => SurvivalScreen(game));
  if (retry) {
    navigator.pushReplacement(route);
  } else {
    navigator.push(route);
  }
}

class SurvivalScreen extends StatefulWidget {
  const SurvivalScreen(this.game, {super.key});
  final GameData game;
  @override
  State<SurvivalScreen> createState() => _SurvivalScreenState();
}

class _SurvivalScreenState extends State<SurvivalScreen> with WidgetsBindingObserver, TickerProviderStateMixin {
  GameData get game => widget.game;
  String t(String ko,String en) => game.t(ko,en);
  final strip = ScrollController();
  List<List<int>> _portraitGroups = [];
  double _portraitWidth = 0;
  final musicOwner = Object();
  final bolts = <Bolt>[];
  final fadingEnemies = <FadingEnemy>[];
  late final AnimationController fadeMotion;
  late final AnimationController motion;
  Timer? tipTimer;
  Timer? celebrationTimer;
  Defender? celebratedUnit;
  Defender? mergingUnit;
  String tip = '';
  Defender? _dragging;
  Offset _grabOffset = Offset.zero;
  bool modal = false;
  double side = 1;
  final random = math.Random();
  final defenders = <Defender>[];
  final invaders = <Invader>[];
  final purchasedLevels = List<int>.filled(WeaponGroup.values.length, 0);
  final heroBonuses = List<int>.filled(WeaponGroup.values.length, 0);

  int _weaponLevel(WeaponGroup group) =>
      purchasedLevels[group.index] + heroBonuses[group.index];

  void _refreshHeroBonuses() {
    final bonus = hero.activeWeaponBonus(defenders);
    for (final unit in allyPool) {
      heroBonuses[unit.weapon.index] =
          hero.allFactions || unit.faction == hero.faction ? bonus : 0;
    }
  }

  final selectedForCombine = <int>{};
  late Hero hero;
  int _recruitProgress = 0;
  Timer? timer;
  int coins = 120, wave = 1, kills = 0;
  static const int enemyLimit = 100;
  static const int allyLimit = 60;
  static const bossRewardRanks = <int, Rank>{
    5: Rank.rare,
    10: Rank.rare,
    15: Rank.unique,
    20: Rank.unique,
    25: Rank.hidden,
    30: Rank.hidden,
    35: Rank.epic,
    40: Rank.epic,
    45: Rank.legendary,
  };
  Rank? _rewardRank;
  AllySpec? _rewardChoice;
  int selectedDefenderIndex = -1;
  static const int _salePrice = 10;
  bool _selectedByTap = false;

  Defender? get _saleTarget {
    if (!_selectedByTap || !active || paused || lost || won || _rewardRank != null) return null;
    final index = selectedDefenderIndex;
    if (index < 0 || index >= defenders.length) return null;
    final unit = defenders[index];
    return unit.rank == Rank.common ? unit : null;
  }

  static const regularWaveMs = 15000;
  static const bossWaveMs = 60000;
  int get waveDurationMs => roundSpecs[wave - 1].boss ? bossWaveMs : regularWaveMs;
  int spawned = 0, waveElapsedMs = 0;
  int get enemiesThisWave => 7 + wave * 2;
  int get secondsLeft => math.max(0, (waveDurationMs - waveElapsedMs + 999) ~/ 1000);
  final heroClock = AttackClock();
  static const tickDuration = Duration(milliseconds: 350);
  static final tickSeconds = tickDuration.inMilliseconds / 1000;
  double elapsed = 0;
  bool active = true, paused = false, lost = false, won = false;
  bool bossTimedOut = false;
  bool get bossAlive => roundSpecs[wave - 1].boss && invaders.any((e) => e.boss);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    motion = AnimationController(vsync:this,duration: tickDuration);
    fadeMotion = AnimationController(vsync:this,duration: const Duration(milliseconds:1400))..repeat();
    hero = heroes[random.nextInt(heroes.length)];
    coins += hero.startGold;
    _refreshHeroBonuses();
    game.battleMusic(musicOwner, wave);
    game.addListener(_onAccountInvalidated);
    timer = Timer.periodic(tickDuration, (_) => tick());
  }

  void _onAccountInvalidated() {
    if (!mounted || game._revokedBattleOwner != musicOwner) return;
    if (!active && timer == null) return;
    active = false;
    paused = true;
    timer?.cancel();
    timer = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).popUntil((route) => route.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(t(
        '계정 인증이 해제되어 게스트로 전환되었습니다.',
        'Your account session ended. You are now a guest.'))));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && active && !paused) {
      setState(() { paused = true; _dragging = null; });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    timer?.cancel();
    game.removeListener(_onAccountInvalidated);
    game.leaveBattle(musicOwner);
    tipTimer?.cancel();
    celebrationTimer?.cancel();
    strip.dispose();
    motion.dispose();
    fadeMotion.dispose();
    super.dispose();
  }

  void flash(String text) {
    tipTimer?.cancel();
    setState(() => tip = text);
    tipTimer = Timer(const Duration(milliseconds:1800), () {
      if (mounted) setState(() => tip = '');
    });
  }

  // Merges and sales shift individual field indices.
  void _refreshPortraits({bool revealNewest = true}) {
    final groups = <(AllySpec, Rank), List<int>>{};
    for (var i = 0; i < defenders.length; i++) {
      final unit = defenders[i];
      (groups[(unit.type, unit.rank)] ??= <int>[]).add(i);
    }
    _portraitGroups = [
      for (final type in allyPool)
        for (final rank in Rank.values)
          if (groups[(type, rank)] case final indices?) indices,
    ];
    if (!revealNewest) return;
    // Keep the player's original pick focused when a hero grants extra units.
    final indexToReveal = selectedDefenderIndex;
    final acquired = defenders[indexToReveal];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !strip.hasClients || indexToReveal >= defenders.length ||
          !identical(defenders[indexToReveal], acquired)) return;
      final index = _portraitGroups.indexWhere((group) => group.contains(indexToReveal));
      if (index < 0) return;
      final position = strip.position;
      final left = index * _portraitWidth;
      final right = left + _portraitWidth;
      if (left < position.pixels) {
        strip.jumpTo(left);
      } else if (right > position.pixels + position.viewportDimension) {
        strip.jumpTo(math.min(position.maxScrollExtent, right - position.viewportDimension));
      }
    });
  }

  Offset _randomAllyPosition() {
    var best = const Offset(.5,.46);
    double gap = -1;
    // Sample inside the diamond so crowded summons don't cluster on the wall.
    for (int i=0;i<96;i++) {
      final u = random.nextDouble() - .5;
      final v = random.nextDouble() - .5;
      final p = _yardCenter + Offset((u-v)*_yardWidth, (u+v)*_yardHeight);
      var dist = (p-heroSpot).distance;
      if (dist < _heroClearance) continue;
      for (final unit in defenders) { dist = math.min(dist,(unit.position-p).distance); }
      if (dist>gap) { best=p; gap=dist; }
      if (gap>.105) break;
    }
    return best;
  }

  int unitAt(Offset p) {
    int hit = -1;
    double limit = math.max(18.0/side, _allyExtent(defenders.length)/2);
    for (int i=0;i<defenders.length;i++) {
      final d = (p/side - defenders[i].position).distance;
      if (d<limit) { limit=d; hit=i; }
    }
    return hit;
  }

  void _grabSelected(DragDownDetails details) {
    _dragging = null;
    final i = selectedDefenderIndex;
    if (i < 0 || !active || paused || modal) return;
    final point = details.localPosition / side;
    final unit = defenders[i];
    final offset = unit.position - point;
    // In the shared part of two sprites the already selected unit wins.
    if (offset.distance > _allyExtent(defenders.length) / 2 &&
        ((point - heroSpot).distance < .061 || unitAt(details.localPosition) != i)) return;
    _dragging = unit;
    _grabOffset = offset;
  }

  void _moveSelected(Offset point) {
    final i = selectedDefenderIndex;
    if (_dragging == null || i < 0 || !identical(_dragging, defenders[i]) ||
        !active || paused || modal) return;
    setState(() {
      _separateAllies(defenders, drag: (index: i, target: point / side + _grabOffset));
    });
  }

  Offset _enemyPosition(Invader enemy) => onRoad(enemy.progress);
  double _mapDistance(Offset a, Offset b) => (a-b).distance;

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


  void _fire(Offset origin, double range, Attack attack, AttackClock clock,
      int upgrades, Color color) {
    var target = _nearestEnemyInRange(origin, range);
    final shots = clock.advance(attack, tickSeconds, inRange: target != null);
    for (var i = 0; i < shots; i++) {
      target ??= _nearestEnemyInRange(origin, range);
      if (target == null) break;
      bolts.add(Bolt(origin, _enemyPosition(target), color));
      target.hit(attack, upgrades);
      if (target.hp <= 0) {
        invaders.remove(target);
        fadingEnemies.add(FadingEnemy(target.progress, target.boss));
        kills++;
        coins += target.boss ? 32 : 9;
        if (target.boss) {
          _dragging = null;
          // The final boss ends the reward sequence without a unit picker.
          _rewardRank = bossRewardRanks[wave];
        }
        target = null;
      }
    }
  }

  // Grant bonus units directly, without charging gold or triggering recruit rewards.
  void _grantExtras(AllySpec type, int count) {
    for (var i = 0; i < count; i++) {
      defenders.add(Defender(type, Rank.common, position: _randomAllyPosition()));
    }
  }

  void _startWaveRewards() {
    final messages = <String>[];
    if (wave > 1) messages.add(t('웨이브 시작 · 골드 +25', 'Next wave · +25 gold'));
    final reward = hero.waveReward;
    if (reward != null && random.nextInt(100) < reward.percent) {
      final type = allyPool.firstWhere((unit) => unit.spriteId == reward.spriteId);
      _grantExtras(type, 1);
      // A passive reinforcement must not change the current selection or scroll.
      _refreshPortraits(revealNewest: false);
      _settleAfterPlacement(defenders);
      messages.add(t('이리스 · 초급 ${type.label(game)} +1기',
          'Iris · +1 Common ${type.label(game)}'));
    }
    if (messages.isNotEmpty) flash(messages.join('  ·  '));
  }

  void _spawnDue() {
    final total = enemiesThisWave;
    final spec = roundSpecs[wave - 1];
    // Multiple enemies can arrive in one tick. Stagger their positions by age.
    while (spawned < total && invaders.length < enemyLimit &&
        spawned * waveDurationMs <= waveElapsedMs * total) {
      // The first spawn happens exactly once, including wave 1 and boss waves.
      if (spawned == 0) _startWaveRewards();
      final regular = spec.boss && spawned > 0;
      final enemy = Invader(regular ? roundSpecs[wave - 2] : spec);
      final ageMs = waveElapsedMs - spawned * waveDurationMs / total;
      enemy.progress = enemy.step * ageMs / tickDuration.inMilliseconds;
      invaders.add(enemy);
      spawned++;
    }
  }

  void tick() {
    if (!mounted || !active || modal || paused || lost || won || _rewardRank != null) return;
    setState(() {
      fadingEnemies.removeWhere((e) => DateTime.now().difference(e.at).inMilliseconds >= 1400);
      elapsed += tickSeconds;
      bolts.clear();
      waveElapsedMs += tickDuration.inMilliseconds;
      for (final enemy in invaders) {
        enemy.progress = (enemy.progress + enemy.step) % 1.0;
      }
      _spawnDue();
      // Check before granting rewards or letting another attack land after time.
      bossTimedOut = waveElapsedMs >= waveDurationMs && bossAlive;
      if (!bossTimedOut && wave < roundSpecs.length && waveElapsedMs >= waveDurationMs &&
          invaders.length < enemyLimit) {
        game.completeWave(wave);
        // Subtract the outgoing duration before switching to a different wave.
        waveElapsedMs -= waveDurationMs;
        wave++;
        game.battleMusic(musicOwner, wave);
        spawned = 0;
        coins += 25;
        game.saveBattle(wave, elapsed, coins);
        _spawnDue();
      }
      if (bossTimedOut || invaders.length >= enemyLimit) {
        lost = true;
        active = false;
        game.saveBattle(wave, elapsed, coins);
      }
      if (!lost) {
        for (final unit in defenders) {
          _fire(unit.position, unit.range, unit.attack, unit.clock,
              _weaponLevel(unit.weapon), unit.faction.accent);
        }
        final attack = hero.attack;
        if (attack != null) _fire(heroSpot, .42, attack, heroClock, 0, cyan);
      }
      if (!lost && wave == roundSpecs.length && waveElapsedMs >= waveDurationMs &&
          spawned == enemiesThisWave && invaders.isEmpty) {
        game.completeWave(wave);
        won = true;
        active = false;
        game.saveBattle(wave, elapsed, coins);
      }
    });
    if (active) motion.forward(from:0);
  }

  // Only summons, merge results and confirmed boss picks enter here.
  // Track acquisitions for this run, independent of the current roster.
  void _addAlly(Defender unit, {required bool merged, String? notice}) {
    defenders.add(unit);
    _dragging = null;
    selectedForCombine.clear();
    _selectedByTap = false;
    selectedDefenderIndex = defenders.length - 1;
    final rule = hero.recruitReward;
    if (rule != null && unit.type.spriteId == rule.spriteId) {
      _recruitProgress++;
      final name = unit.type.label(game);
      if (_recruitProgress >= rule.every) {
        _recruitProgress = 0;
        if (rule.copies > 0) _grantExtras(unit.type, rule.copies);
        coins += rule.gold;
        final effect = rule.gold > 0
            ? t('골드 +${rule.gold}', '+${rule.gold} gold')
            : t('초급 $name +${rule.copies}기', '+${rule.copies} Common $name');
        final reward = '${heroName(game, hero)} · $effect';
        notice = notice == null ? reward : '$notice  ·  $reward';
      } else {
        notice ??= '${heroName(game, hero)} · $name $_recruitProgress/${rule.every}';
      }
    }
    if (notice != null) flash(notice);
    _refreshPortraits();
    if (hero.bonusRequirement != null) _refreshHeroBonuses();
    _settleAfterPlacement(defenders);
    final celebrate = unit.rank.index >= Rank.hidden.index;
    game.tap(merge: merged, celebrate: celebrate);
    if (merged) mergingUnit = unit;
    if (!celebrate) return;
    celebratedUnit = unit;
    celebrationTimer?.cancel();
    celebrationTimer = Timer(const Duration(seconds: 5), () {
      setState(() => celebratedUnit = null);
    });
  }

  void _claimReward() {
    final rank = _rewardRank;
    final choice = _rewardChoice;
    if (!active || rank == null || choice == null) return;
    setState(() {
      _rewardRank = null;
      _rewardChoice = null;
      final unit = Defender(choice, rank, position: _randomAllyPosition());
      _addAlly(unit, merged: false, notice: t(
          '보스 보상 · ${rankName(game, rank)} ${choice.label(game)} 합류',
          'Boss reward · ${rankName(game, rank)} ${choice.label(game)} joined'));
    });
  }

  Widget _rewardOverlay(Rank rank) {
    final title = rankName(game, rank);
    final choice = _rewardChoice;
    return Material(color: const Color(0xd809071b), child: SafeArea(
      minimum: const EdgeInsets.all(10),
      child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460, maxHeight: 650),
        child: frame(Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 6),
          label(t('WAVE $wave  ·  ${roundSpecs[wave - 1].name} 처치',
              'WAVE $wave  ·  Boss defeated'), 17, amber),
          const SizedBox(height: 4),
          label(t('$title 유닛 1기 선택', 'Choose one $title unit'), 25, rank.color),
          const SizedBox(height: 4),
          label(t('아군이 ${allyLimit}기 이상이어도 받을 수 있어요',
              'You can recruit even at or above $allyLimit allies'), 14),
          const SizedBox(height: 10),
          Flexible(child: GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisExtent: 60, crossAxisSpacing: 6, mainAxisSpacing: 6),
            itemCount: allyPool.length,
            itemBuilder: (_, i) => _rewardCard(allyPool[i], rank),
          )),
          const SizedBox(height: 10),
          SizedBox(height: 50, width: double.infinity, child: choice == null
              ? frame(Center(child: label(t('유닛을 선택하세요', 'Select a unit'), 17)),
                  fill: bg, trim: const Color(0xff81728e))
              : button(t('${choice.label(game)} 받기', 'Recruit ${choice.label(game)}'),
                  _claimReward, gold: true, icon: Icons.check)),
        ])),
      )),
    ));
  }

  Widget _rewardCard(AllySpec type, Rank rank) {
    final selected = _rewardChoice == type;
    final count = defenders.where((u) => u.type == type && u.rank == rank).length;
    final name = type.label(game);
    final info = t('보유 ${count}기', 'Owned $count');
    return Semantics(selected: selected, child: press('$name · $info', () {
      setState(() => _rewardChoice = type);
    }, DecoratedBox(
      decoration: BoxDecoration(
        color: selected ? const Color(0xff53391f) : bg,
        border: Border.all(color: selected ? amber : const Color(0xff544665), width: 2),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: Row(children: [
        _rankPortrait(game, type, rank, side: 38),
        const SizedBox(width: 5),
        Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          label(name, 16, selected ? amber : cream),
          const SizedBox(height: 3),
          label('$info  ·  Lv.${_weaponLevel(type.weapon)}', 12, const Color(0xffcec5de)),
        ])),
        if (selected) const Icon(Icons.check_circle, size: 16, color: amber),
      ])),
    )));
  }

  void summon() {
    if (lost || won || _rewardRank != null) return;
    if (defenders.length >= allyLimit) {
      flash(t('일반 소환 한도 ${allyLimit}기 · 조합으로 자리를 확보하세요','Summon limit: $allyLimit. Merge to free space.'));
      return;
    }
    if (coins < 20) {
      flash(t('골드가 부족합니다','Not enough gold'));
      return;
    }
    setState(() {
      coins -= 20;
      final rank = Rank.roll(random);
      final entry = allyPool[random.nextInt(allyPool.length)];
      final result = Defender(entry, rank, position: _randomAllyPosition());
      _addAlly(result, merged: false);
    });
  }

  void _sellAlly(Defender unit) {
    // Reject a stale tap if the selection changed while the button was pressed.
    if (!mounted || modal || _dragging != null || !identical(_saleTarget, unit)) return;
    setState(() {
      defenders.removeAt(selectedDefenderIndex);
      coins += _salePrice;
      selectedDefenderIndex = -1;
      _selectedByTap = false;
      selectedForCombine.clear();
      if (identical(mergingUnit, unit)) mergingUnit = null;
      _refreshPortraits(revealNewest: false);
      if (hero.bonusRequirement != null) _refreshHeroBonuses();
      _settleAfterPlacement(defenders);
    });
    game.tap();
    flash(t('${unit.type.label(game)} 1기 판매 · +$_salePrice 골드',
        'Sold 1 ${unit.type.label(game)} · +$_salePrice gold'));
  }

  bool get canCombine {
    if (selectedForCombine.length != 3) return false;
    final chosen = selectedForCombine.map((i) => defenders[i]).toList();
    final first = chosen.first;
    return first.rank != Rank.mythic &&
        chosen.every((unit) => unit.type == first.type && unit.rank == first.rank);
  }


  void combineSelected() {
    if (!canCombine || _rewardRank != null) return;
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
      final result = Defender(entry, nextRank, position: _clampToFriendlyZone(position));
      _addAlly(result, merged: true,
          notice: t('조합 성공  ', 'Merged  ') + result.type.label(game));
    });
  }


  bool _mergeable(List<int> group) =>
      group.length >= 3 && defenders[group.first].rank != Rank.mythic;

  void _selectPortrait(List<int> group) {
    setState(() {
      _dragging = null;
      _selectedByTap = true;
      final marked = group.any(selectedForCombine.contains);
      selectedForCombine.clear();
      final current = group.indexOf(selectedDefenderIndex);
      if (!marked && _mergeable(group)) {
        // Keep the focused unit in the trio, even when there are extra copies.
        selectedDefenderIndex = current < 0 ? group.first : group[current];
        selectedForCombine.add(selectedDefenderIndex);
        selectedForCombine.addAll(group.where((i) => i != selectedDefenderIndex).take(2));
      } else {
        selectedDefenderIndex = group[(current + 1) % group.length];
      }
    });
  }

  Future<void> info() async {
    modal = true;
    final rule = hero.recruitReward;
    await popup(context,heroName(game,hero),Column(children:[
      characterTile(game.character(hero.spriteId), side: 96),
      label(hero.faction.title(game), 17, hero.faction.accent),
      Text(heroAttackLabel(game, hero)),
      Text(ability(game,hero)),
      if (rule != null && rule.every > 1)
        Padding(padding: const EdgeInsets.only(top: 8), child: Text(
          t('획득 진행도  ·  $_recruitProgress/${rule.every}',
              'Progress toward next reward  ·  $_recruitProgress/${rule.every}'),
          style: const TextStyle(color: cyan),
        )),
      const SizedBox(height: 12),
      Text(t('12시 고정 영웅 · 소환 및 조합 제외','Fixed hero · Cannot summon or merge'),style:const TextStyle(color:amber)),
      const Divider(),
      Text(_heroStory(game, hero), style: const TextStyle(color: cream, height: 1.4)),
    ]));
    modal = false;
  }

  Future<void> upgrade() async {
    modal = true;
    await popup(context,t('강화','Upgrade'),StatefulBuilder(builder:(ctx,refresh) => Column(children:[
      label(t('보유 골드  $coins','Gold  $coins'),20,amber),
      Text(t('이번 전투에 소환하거나 조합한 같은 계열의 모든 유닛에 적용됩니다. 초급부터 신화까지 강화 단계를 공유해요.',
          'All ranks in a weapon group share upgrades for this battle, including future summons and merges.'),
          style: _guideText),
      for (final group in WeaponGroup.values) Builder(builder: (_) {
        final level = _weaponLevel(group);
        final bonus = heroBonuses[group.index];
        final price = group.costAt(purchasedLevels[group.index]);
        final names = [for (final unit in allyPool) if (unit.weapon == group) unit.label(game)];
        return ListTile(contentPadding:EdgeInsets.zero,
          title:Text('${groupName(game,group)}  Lv.$level',style:const TextStyle(fontSize:16)),
          subtitle: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(names.join(' · ')),
            if (bonus > 0)
              Text(t('영웅 시너지 +$bonus 포함', 'Includes +$bonus hero synergy'),
                  style: const TextStyle(color: amber, fontSize: 13)),
          ]),
          trailing:TextButton(onPressed:coins>=price ? (){
            setState(() { coins-=price; purchasedLevels[group.index]++; });
            game.tap();
            refresh((){});
          }:null,child:Text(t('$price 골드','$price Gold'))));
      }),
    ])));
    modal = false;
  }

  void exit() {
    game.saveBattle(wave,elapsed,coins);
    Navigator.of(context).pop();
  }

  void pause() {
    if (paused) game.audio.resumeBattle();
    setState(() { paused = !paused; _dragging = null; });
  }

  Widget overlay() => ColoredBox(color: const Color(0xb309051b),
    child: Center(child: SizedBox(width:285,child:frame(Column(mainAxisSize:MainAxisSize.min,children:[
      const SizedBox(height: 10),
      label(won ? t('방어 성공','Victory') : lost ? t('방어 실패','Defeat') : t('일시정지','Paused'),28,amber),
      const SizedBox(height: 8),
      label('WAVE $wave    ${clock(elapsed)}    ${t('처치','Kills')} $kills'),
      if (lost) label(bossTimedOut
          ? t('60초 안에 보스를 처치하지 못했습니다', 'Boss not defeated within 60s')
          : t('적이 100기에 도달했습니다', 'Enemy limit reached'), 16, red),
      const SizedBox(height: 14),
      SizedBox(height:54,child: button(active ? t('계속하기','Resume') : t('다시 시작','Retry'),(){
        if (active) {
          pause();
        } else {
          _enterBattle(context, game, retry: true);
        }
      },gold:true)),
      SizedBox(height:50,child:button(t('설정','Settings'),() async {
        await Navigator.push(context,MaterialPageRoute<void>(builder:(_)=>SettingsPage(game)));
        if(mounted) setState((){});
      })),
      SizedBox(height:50,child:button(t('메인으로','Main menu'),exit)),
    ])))));

  Widget counter(double w, Rect icon,String title, int n,int max,Color color, {int extra = 0}) =>
    Expanded(child:Column(children:[
      Expanded(child:Row(mainAxisAlignment:MainAxisAlignment.center,children:[
        tile(game.atlas,icon,side:w*.058), SizedBox(width:w*.014),
        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
          label('$title   $n / $max', w*.045),
          if (extra > 0) label('  +$extra', w*.045, amber),
        ]))),
      ])),
      SizedBox(height:w*.022,child:meter(n/max,color)),
    ]));

  Future<void> waveInfo() async {
    final spec = roundSpecs[wave - 1];
    modal = true;
    try {
      await popup(context, 'WAVE $wave / ${roundSpecs.length}', Column(children: [
        Text(t('일반 웨이브는 15초, 보스 웨이브는 60초입니다. 일반 적은 다음 웨이브에도 남습니다. 보스를 60초 안에 처치하지 못하면 패배합니다.',
            'Normal waves last 15s. Regular enemies carry over. Defeat each boss within its 60s wave or lose.')),
        const SizedBox(height: 8),
        Text(t('이번 웨이브 출현  $spawned / $enemiesThisWave',
            'Spawned this wave  $spawned / $enemiesThisWave'), style: const TextStyle(color: amber)),
        if (bossRewardRanks[wave] case final rank?)
          Text(t('보스 처치 보상 · ${rankName(game, rank)} 유닛 1기 선택',
              'Boss reward · Choose one ${rankName(game, rank)} unit'),
              style: TextStyle(color: rank.color)),
        for (final enemy in [if (spec.boss) roundSpecs[wave - 2], spec])
          ListTile(
            title: Text('${enemy.boss && !game.english ? "보스 · " : ""}${t(enemy.name, enemy.boss ? "Boss" : "Enemy")} · ${enemy.size.label(game)}'),
            subtitle: Text('HP ${enemy.hp}  ·  ${t("보호막", "Shield")} ${enemy.shield}\n'
                '${t("방어력", "Armor")} ${enemy.armor}'),
          ),
        const Divider(),
        sizeGuide(game),
      ]));
    } finally {
      modal = false;
    }
  }

  Widget hud(double w) => Column(children:[
    SizedBox(height:w*.103, child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      SizedBox(width:w*.12,child:press(t('일시정지','Pause'),pause,
        tile(game.atlas,const Rect.fromLTRB(15,779,73,828),fit:BoxFit.fill))),
      Expanded(flex:5,child:press(t('웨이브 정보','Wave info'),waveInfo,
        frame(Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Expanded(child: label('WAVE $wave/${roundSpecs.length}', w*.041)),
          const SizedBox(width: 3),
          if (!bossAlive && secondsLeft > 0) ...[
            label('${secondsLeft}s', w*.038, secondsLeft <= 3 ? red : amber),
            const SizedBox(width: 3),
          ],
          Icon(Icons.info_outline, color: cream, size: w*.036),
        ])))),
      Expanded(flex:3,child:frame(Row(children:[
        tile(game.atlas,const Rect.fromLTRB(282,786,306,819),side:w*.044),
        Expanded(child:label(clock(elapsed),w*.042)),
      ]),pad:8)),
      Expanded(flex:3,child:frame(Row(children:[
        tile(game.atlas,const Rect.fromLTRB(401,788,432,818),side:w*.05),
        Expanded(child:label('$coins',w*.043,amber)),
      ]),pad:8)),
    ])),
    SizedBox(height:w*.114,child:frame(Row(children:[
      counter(w,const Rect.fromLTRB(54,839,82,865),t('적','Foes'),invaders.length,enemyLimit,red),
      const VerticalDivider(color:amber),
      counter(w,const Rect.fromLTRB(307,838,343,864),t('아군','Allies'),
          math.min(defenders.length, allyLimit), allyLimit, cyan,
          extra: math.max(0, defenders.length - allyLimit)),
    ]),pad:8)),
  ]);

  Widget _sellButton(Defender unit) {
    final center = unit.position * side;
    final radius = side * _allyExtent(defenders.length) / 2;
    const width = 66.0, height = 40.0;
    final name = unit.type.label(game);
    return Positioned(
      key: ObjectKey(unit),
      left: (center.dx + radius * .65).clamp(0.0, math.max(0.0, side - width)).toDouble(),
      top: (center.dy - radius * .75 - height).clamp(0.0, math.max(0.0, side - height)).toDouble(),
      width: width, height: height,
      child: press(t('$name 1기 판매, $_salePrice 골드', 'Sell 1 $name for $_salePrice gold'),
        () => _sellAlly(unit),
        Container(
          margin: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: panel,
            border: Border.all(color: amber, width: 2),
            borderRadius: BorderRadius.circular(6),
            boxShadow: const [BoxShadow(color: bg, offset: Offset(0, 2))],
          ),
          child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              label(t('판매', 'Sell'), 14),
              const SizedBox(width: 4),
              tile(game.atlas, const Rect.fromLTRB(401,788,432,818), side: 13),
              label(' $_salePrice', 14, amber),
            ],
          ))),
        ),
      ),
    );
  }

  Widget field(double w) => SizedBox.square(dimension:w,child:GestureDetector(
    behavior:HitTestBehavior.opaque,
    onTapUp:(details){
      final point = details.localPosition;
      if ((point/side-heroSpot).distance<.061) { info(); return; }
      setState(() {
        selectedForCombine.clear();
        _dragging = null;
        selectedDefenderIndex = unitAt(point);
        _selectedByTap = selectedDefenderIndex >= 0;
      });
    },
    onPanDown: _grabSelected,
    onPanStart: (details) => _moveSelected(details.localPosition),
    onPanUpdate: (details) => _moveSelected(details.localPosition),
    onPanEnd: (_) => _dragging = null,
    onPanCancel: () => _dragging = null,
    child:Stack(fit:StackFit.expand,children:[
      RepaintBoundary(child:RawImage(image:game.board,fit:BoxFit.fill,
        filterQuality:FilterQuality.medium)),
      ClipRect(child:CustomPaint(painter:FieldPainter(game,hero,defenders,invaders,bolts,
        selectedDefenderIndex,selectedForCombine,motion, fadingEnemies, fadeMotion))),
      if (mergingUnit case final unit?)
        IgnorePointer(key: ObjectKey(unit), child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: const Duration(milliseconds: 650),
          onEnd: () => setState(() => mergingUnit = null),
          builder: (_, progress, __) => CustomPaint(
            painter: _MergeBurst(unit.position, unit.rank.color, progress),
          ),
        )),
    ])));

  Widget _bossClock(double w) {
    final spec = roundSpecs[wave - 1];
    final color = secondsLeft <= 10 ? red : amber;
    return Center(child: FittedBox(fit: BoxFit.scaleDown, child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.hourglass_bottom, color: color, size: w * .055),
        SizedBox(width: w * .014),
        label(t('보스 · ${spec.name}', 'BOSS · WAVE $wave'), w * .041, cream),
        SizedBox(width: w * .03),
        label(clock(secondsLeft.toDouble()), w * .061, color),
      ],
    )));
  }

  Widget _celebration(Defender unit, double w) {
    final rank = rankName(game, unit.rank);
    final name = unit.type.label(game);
    final accent = unit.rank.color;
    return IgnorePointer(child: Semantics(liveRegion: true, child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          bg.withValues(alpha: 0), bg.withValues(alpha: .94),
          bg.withValues(alpha: .94), bg.withValues(alpha: 0),
        ], stops: const [0, .16, .84, 1]),
      ),
      child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: w*.05, color: amber),
          SizedBox(width: w*.02),
          label(t('축하합니다!', 'Congratulations!'), w*.05, amber),
          SizedBox(width: w*.025),
          label('[$rank] $name', w*.05, accent),
          SizedBox(width: w*.02),
          Icon(Icons.auto_awesome, size: w*.05, color: amber),
        ],
      ))),
    )));
  }

  Widget portraitsBar(double w) {
    _portraitWidth = w * .164;
    return SizedBox(height: w * .165, child: frame(
      defenders.isEmpty
          ? Center(child: label(t('소환을 눌러 아군을 배치하세요', 'Tap Summon to deploy your allies'), w * .042))
          : ListView.builder(
              controller: strip,
              scrollDirection: Axis.horizontal,
              itemExtent: _portraitWidth,
              itemCount: _portraitGroups.length,
              itemBuilder: (_, index) => _portrait(_portraitGroups[index]),
            ),
      pad: 7,
    ));
  }

  Widget _portrait(List<int> group) {
    final unit = defenders[group.first];
    final marked = group.any(selectedForCombine.contains);
    final focused = group.contains(selectedDefenderIndex);
    final ready = _mergeable(group);
    final rank = rankName(game, unit.rank);
    final name = unit.type.label(game);
    final count = group.length;
    final title = t('$rank $name ${count}기', '$rank $name, $count units');
    return press(title, () => _selectPortrait(group), frame(
      Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
        _rankPortrait(game, unit.type, unit.rank),
        Positioned(top: -5, right: -5, child: Container(
          color: ready ? amber : panel,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: label('*$count', 12, ready ? bg : cream),
        )),
        if (marked) const Align(alignment: Alignment.bottomLeft,
            child: Icon(Icons.check_circle, color: amber, size: 14)),
        Align(alignment: Alignment.bottomCenter,
            child: Container(height: 3, color: unit.rank.color)),
      ]),
      trim: marked ? amber : focused ? cyan : unit.rank.color,
      fill: marked ? const Color(0xff765331) : bg, pad: 6,
    ));
  }

  Widget commands(double w) => SizedBox(height:math.max(45.0,w*.106),child:Row(
    crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Expanded(flex:4,child:artButton(game,const Rect.fromLTRB(18,1479,204,1531),
        '소환 20 골드','Summon 20',summon,gold:true,icon:Icons.casino)),
      Expanded(flex:3,child:artButton(game,const Rect.fromLTRB(209,1479,349,1531),
        '조합','Merge',(){
          if (canCombine) { combineSelected(); }
          else { flash(t('금색 수량이 표시된 초상화를 먼저 누르세요','Tap a portrait with a gold count first')); }
        },icon:Icons.swap_horiz)),
      Expanded(flex:3,child:artButton(game,const Rect.fromLTRB(354,1479,493,1531),
        '강화','Upgrade',upgrade,icon:Icons.hardware)),
    ]));

  String selection() {
    if (tip.isNotEmpty) return tip;
    if (canCombine) {
      final unit = defenders[selectedForCombine.first];
      final name = '${rankName(game, unit.rank)} ${unit.type.label(game)}';
      return t('$name 3기 선택 · 조합 가능', '$name ×3 · Merge ready');
    }
    if (selectedDefenderIndex < 0) return t('아군을 선택한 뒤 드래그하세요','Tap an ally, then drag it');
    final unit = defenders[selectedDefenderIndex];
    final damage = unit.attack.label(game, upgrades: _weaponLevel(unit.weapon));
    return '${rankName(game,unit.rank)} ${unit.type.label(game)}   ${t('공격','ATK')} $damage   ${t('사거리','Range')} ${(unit.range*100).round()}%';
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop:false,
    onPopInvokedWithResult:(didPop,_) {
      if (!didPop && _rewardRank == null) { if (!active) { exit(); } else { pause(); } }
    },
    child: Stack(fit: StackFit.expand, children: [
      IgnorePointer(ignoring: _rewardRank != null,
          child: ExcludeFocus(excluding: _rewardRank != null, child: _battleView())),
      if (_rewardRank case final rank?) _rewardOverlay(rank),
    ]));

  Widget _battleView() => Portrait(game, (w,h) {
      final inner = w*.95;
      final height = h - inner*(.217+.165) - math.max(45.0,inner*.106) - 10;
      // Keep the board still when the celebration temporarily replaces the clock.
      final reserved = roundSpecs[wave - 1].boss ? w * .09 : 0.0;
      side = math.min(w, height - reserved);
      final above = math.max(reserved, (height - side) / 2);
      final below = math.max(0.0, height - side - above);
      final notice = celebratedUnit;
      return Stack(fit:StackFit.expand,children:[
        Column(children:[
          const SizedBox(height:4),
          SizedBox(width:inner,child:hud(inner)),
          Expanded(child:Stack(fit:StackFit.expand,children:[
            RepaintBoundary(child:CustomPaint(painter:_StarField())),
            Positioned(top: above, left: (w-side)/2, child:Stack(
            alignment:Alignment.center,children:[
              field(side),
              if (_saleTarget case final target?) _sellButton(target),
              if (below<w*.09) Positioned(bottom:side*.018,left:side*.03,right:side*.03,child:IgnorePointer(
                child:Center(child:Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),
                  color:const Color(0xd4100e29),child:label(selection(),side*.034,canCombine ? amber : cream))))),
            ])),
            if (below>=w*.09) Positioned(bottom:below*.5-w*.03,left:w*.03,right:w*.03,
              height:w*.06,child:label(selection(),w*.04,canCombine ? amber : cream)),
            if (notice != null || bossAlive)
              Positioned(top: math.max(0.0, above / 2 - w * .045),
                left: 0, right: 0, height: w * .09, child: IgnorePointer(
                  child: notice != null ? _celebration(notice, w) : _bossClock(w),
                )),
          ])),
          SizedBox(width:inner,child:portraitsBar(inner)),
          SizedBox(width:inner,child:commands(inner)),
          const SizedBox(height:6),
        ]),
        if (paused || lost || won) Positioned.fill(child:overlay()),
      ]);
    }, onGuideVisibilityChanged: (visible) => modal = visible);
}

