part of 'main.dart';

class SkyHome extends StatefulWidget {
  const SkyHome({super.key, this.onLobbyReady});
  final VoidCallback? onLobbyReady;
  @override
  State<SkyHome> createState() => _SkyHomeState();
}

class _SkyHomeState extends State<SkyHome> with WidgetsBindingObserver {
  final game = GameData();
  double progress = 0;
  bool ready = false, failed = false, illustrated = false;
  String t(String ko,String en) => game.t(ko,en);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    game.setForeground(state == AppLifecycleState.resumed);
  }

  Future<void> load() async {
    try {
      if (!illustrated) {
        game.atlas = await game.load('backgrounds/sky-atlas.webp');
        if (!mounted) return;
        setState(() => illustrated = true);
      }
      final start = DateTime.now();
      await game.restore();
      if (!mounted) return;
      final restoreSession = game.session.restore();
      setState(() => progress = .22);
      game.cast = await game.load('sprites/pixel-roster-sample.png');
      if (!mounted) return;
      setState(() => progress = .4);
      await game.loadCharacters((fraction) {
        if (mounted) setState(() => progress = .4 + .48 * fraction);
      });
      if (!mounted) return;
      game.board = await game.load('backgrounds/pixel-battlefield.webp');
      await restoreSession;
      await Future<void>.delayed(Duration(milliseconds: math.max(0, 1250 - DateTime.now().difference(start).inMilliseconds)));
      if (!mounted) return;
      setState(() => progress = 1);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      setState(() => ready = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Queried by the host-side release gate; no account data and no upload.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          debugPrint('FATE_STARTUP_LOBBY_READY');
        }
        widget.onLobbyReady?.call();
        if (!kIsWeb) game.audio.setMusic(game.music);
      });
    } catch (e) {
      debugPrint('Loading: $e');
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    game.dispose();
    super.dispose();
  }

  void open(Widget page) {
    game.tap();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void startBattle() => _enterBattle(context, game);

  Widget welcome(double w, double h) => Stack(fit: StackFit.expand, children: [
    if (illustrated) ...[
      CustomPaint(painter: _StarField()),
      Positioned(left:0,right:0,top:(h-w*1.49)*.45,height:w*1.32,
        child:ShaderMask(blendMode:BlendMode.dstIn,
          shaderCallback:(r)=>const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
            colors:[Colors.transparent,Colors.white,Colors.white,Colors.transparent],
            stops:[0,.034,.93,1]).createShader(r),
          child:tile(game.atlas,const Rect.fromLTRB(5,5,507,654),fit:BoxFit.fill))),
      const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: [.76,1],
        colors: [Colors.transparent, bg]))),
    ] else const Center(child: CircularProgressIndicator(color: amber)),
    if (!ready) Positioned(left: w*.09, right: w*.09, bottom: h*.042, child: failed
      ? SizedBox(height: 56, child: button('다시 불러오기', () {
          setState(() { failed = false; progress = 0; });
          load();
        }))
      : Column(children: [
          label(t('✦  전투 준비 중  ✦','✦  Preparing  ✦'), w*.065),
          const SizedBox(height: 8),
          SizedBox(height: w*.07, child: TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 330), tween: Tween(begin: 0.0, end: progress),
            builder: (_,v,__) => Stack(fit: StackFit.expand, children: [
              meter(v,cyan), Align(alignment: Alignment.centerRight,
                child: Padding(padding: const EdgeInsets.only(right: 9), child: label('${(v*100).round()}%', w*.04))),
            ]))),
        ])),
  ]);

  Widget _unitEntry(Rank rank, AllySpec unit) {
    final attack = rank.attacks[unit.spriteId]!;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: characterTile(game.character(unit.spriteId), side: 42),
      title: Text(unit.label(game)),
      subtitle: Text('${groupName(game, unit.weapon)}\n'
          '${attack.label(game)}  ·  ${t("강화", "Upgrade")} +${attack.bonus}'),
    );
  }

  bool checkingAccess = false;

  Future<void> withEmail(VoidCallback action) async {
    if (checkingAccess) return;
    game.tap();
    checkingAccess = true;
    try {
      final linked = await game.session.requireLink(context);
      if (linked && mounted && ModalRoute.of(context)?.isCurrent == true) action();
    } finally {
      checkingAccess = false;
    }
  }

  void showRank() => withEmail(() {
    popup(context, t('랭크', 'Rank'), _Rankings(game));
  });

  void summonGuide() {
    game.tap();
    popup(context, t('소환','Summon'),
      Column(children: [
        Text(t('전투 중 20골드로 아군 1기를 소환합니다. 같은 종류·등급 3기를 조합하면 다음 등급 1기가 무작위로 나옵니다.',
          'Summon one ally for 20 gold in battle. Merge three identical allies of the same rank for a random ally one rank higher.')),
        const SizedBox(height: 9),
        Text(t('보호막을 먼저 깎고, 남은 피해에서 방어력을 뺀 뒤 크기별 배율을 적용합니다.','Shields absorb first, then armor and size apply.')),
        const SizedBox(height: 6),
        sizeGuide(game),
        for (final rank in Rank.values) ...[
          const Divider(),
          label('${rankName(game, rank)}  ${rank.chance}  ·  ${game.t("각", "each")} ${rank.individualChance}', 18, rank.color),
          for (final unit in rank.units) _unitEntry(rank, unit),
        ],
        SizedBox(height: 55, child: button(t('생존 전투 시작','Start battle'), () {
          Navigator.pop(context);
          startBattle();
        }, gold: true)),
      ]));
  }

  void editNickname() => withEmail(() {
    popup(context, t('닉네임 변경', 'Change nickname'), _NicknameEditor(game));
  });

  Widget lobbyTitle(double w, double h) {
    // Keep the complete title and its original sky above the campfire party.
    const sky = Rect.fromLTRB(5, 5, 507, 265);
    final width = math.min(w, (h - w * 1.14) * sky.size.aspectRatio);
    final top = w * .15 + math.max(0.0, h - w * 2.02) / 2;
    Widget art = tile(game.atlas, sky, quality: FilterQuality.none);
    if (width < w) {
      // Only blend the sky margins. The lettering spans x=70..450.
      art = ShaderMask(blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
          stops: [0, .10, .90, 1]).createShader(r),
        child: art);
    }
    return Positioned(top: top, left: (w - width) / 2, width: width,
      height: width / sky.size.aspectRatio,
      child: ShaderMask(blendMode: BlendMode.dstIn,
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
          stops: [0, .065, .89, 1]).createShader(r),
        child: art));
  }

  Widget lobby() => Portrait(game, (w, h) => Column(children: [
    Expanded(child: Stack(fit: StackFit.expand, children: [
      CustomPaint(painter: _StarField()),
      Positioned(bottom:0,left:0,right:0,height:w*.88,
        child:ShaderMask(blendMode:BlendMode.dstIn,
          shaderCallback:(r)=>const LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
            colors:[Colors.transparent,Colors.white],stops:[0,.12]).createShader(r),
          child:tile(game.atlas,const Rect.fromLTRB(518,91,1018,489),fit:BoxFit.fill))),
      lobbyTitle(w, h),
      Positioned(top: w*.014,left: w*.02,right: w*.02,height: w*.15,
        child: Row(children: [
          Expanded(flex: 5,child: frame(Row(children: [
            press(t('계정','Account'),() => game.session.manage(context),
              tile(game.atlas,const Rect.fromLTRB(530,12,610,90),side:w*.105)),
            const SizedBox(width: 5),
            Expanded(child: press(t('${game.nickname} 닉네임 변경','Edit nickname: ${game.nickname}'),
              editNickname, Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(child: Text(game.nickname, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: cream, fontSize: w*.04, height: 1.12))),
                Icon(Icons.edit, size: w*.032, color: amber),
                label(' LV. ${game.level}', w*.034),
              ])),
              Flexible(child: label('${t('경험치','EXP')} ${game.levelProgress} / ${game.levelProgressMax}',w*.028,amber)),
              SizedBox(height:w*.017,width:double.infinity,child:meter(game.levelProgressRatio,cyan)),
            ]))),
          ]),pad:7)),
          SizedBox(width:w*.03),
          Expanded(flex: 4, child: Tooltip(message: t('행동력은 10분마다 1개 회복됩니다. 전투 시작마다 1개를 사용합니다.',
              'One energy recovers every 10 minutes. Starting a battle uses one.'),
            child: SizedBox(height:w*.112,child: frame(Row(children:[
              const Icon(Icons.bolt,color:amber),
              Expanded(child: label('${game.energy} / ${GameData.maxEnergy}',w*.045)),
            ]),pad:8)))),
          SizedBox(width:w*.02),
          SizedBox.square(dimension:w*.117, child: press(t('설정','Settings'), () => open(SettingsPage(game)),
            tile(game.atlas,const Rect.fromLTRB(952,21,1008,77),fit:BoxFit.fill))),
        ])),
    ])),
    Padding(padding: EdgeInsets.fromLTRB(w*.023,0,w*.023,w*.028), child: Column(children:[
      SizedBox(height: w*.135,child: frame(Row(children:[
        tile(game.atlas,const Rect.fromLTRB(557,505,599,541),side:w*.074),
        Expanded(flex: 5,child: label(t('최고 생존 기록','Best run'),w*.044)),
        const VerticalDivider(color: amber),
        Expanded(flex: 4,child: label(clock(game.seconds.toDouble()),w*.057)),
        const VerticalDivider(color: amber),
        Expanded(flex: 4,child: label('WAVE ${game.bestWave}',w*.043)),
      ]))),
      SizedBox(height:w*.013),
      SizedBox(height:w*.226,width:double.infinity,child:artButton(game,const Rect.fromLTRB(529,560,1006,672),
        '생존 전투 시작','Start battle',startBattle,gold:true,icon:Icons.shield)),
      SizedBox(height:w*.012),
      SizedBox(height:w*.143,child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        Expanded(child:button(t('랭크','Rank'),showRank,icon:Icons.emoji_events,size:w*.055)),
        SizedBox(width:w*.02),
        Expanded(child:artButton(game,const Rect.fromLTRB(773,678,1004,749),'소환','Summon',summonGuide,icon:Icons.casino)),
      ])),
    ])),
  ]));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: game,
    builder: (_, __) {
      if (!ready) return Portrait(game, welcome, loading: true);
      if (allowGuest || game.session.linked) return lobby();
      return Portrait(game, (w,h) => Stack(fit: StackFit.expand, children: [
        welcome(w,h),
        Positioned(left: w*.055, right: w*.055, bottom: h*.045,
          child: frame(Column(mainAxisSize: MainAxisSize.min, children: [
            label(t('이메일 로그인', 'Email sign in'), 24, amber),
            const SizedBox(height: 12),
            _EmailForm(game),
          ]), pad: 16)),
      ]));
    },
  );
}

class _NicknameEditor extends StatefulWidget {
  const _NicknameEditor(this.game);
  final GameData game;

  @override
  State<_NicknameEditor> createState() => _NicknameEditorState();
}

class _NicknameEditorState extends State<_NicknameEditor> {
  late final input = TextEditingController(text: widget.game.nickname)
    ..selection = TextSelection(baseOffset: 0, extentOffset: widget.game.nickname.length);
  bool saving = false;
  String? error;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    final game = widget.game;
    final name = input.text.trim();
    if (name.isEmpty || name.contains('@') || name.runes.length > 12) {
      setState(() => error = game.t('이메일 주소가 아닌 닉네임을 1~12자로 입력해 주세요.',
          'Enter a nickname of 1–12 characters without @.'));
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await game.syncProfile(newName: name);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        saving = false;
        error = e is String ? e : game.t('서버에 저장하지 못했어요. 다시 시도해 주세요.',
            'Could not save to the server. Try again.');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.game.t;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(
        controller: input,
        autofocus: true,
        readOnly: saving,
        maxLength: 12,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => save(),
        onChanged: (_) {
          if (error != null) setState(() => error = null);
        },
        decoration: InputDecoration(
          labelText: t('닉네임', 'Nickname'),
          helperText: t('계정에 저장되고 랭크에 공개돼요.', 'Saved to your account and shown in Rank.'),
          helperMaxLines: 2,
          errorText: error,
          errorMaxLines: 2,
          border: const OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      SizedBox(height: 48, width: double.infinity, child: saving
          ? const Center(child: CircularProgressIndicator(color: amber))
          : button(t('저장', 'Save'), save, gold: true)),
    ]);
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage(this.game, {super.key});
  final GameData game;
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _scroll = ScrollController();
  GameData get game => widget.game;
  String t(String ko,String en) => game.t(ko,en);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget row(double w,Rect src,String title,String key,bool value,{List<String>? options}) {
    void change(bool v) {
      game.setting(key,v);
      game.tap();
    }
    final control = frame(Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      if (!value && options == null) const Icon(Icons.square_rounded, color: cream, size: 16),
      Flexible(child: label(options == null ? (value ? 'ON' : 'OFF') : options[value?1:0],w*.044)),
      if (options != null) const Icon(Icons.arrow_drop_down,color: amber)
      else if (value) const Icon(Icons.square_rounded, color: cream, size: 16),
    ]),pad:6,fill: options == null && value ? const Color(0xff008f9e) : panel,
       trim: options == null ? (value ? cyan : Colors.grey) : amber);
    return Row(children: [
      tile(game.atlas,src,side:w*.082), SizedBox(width:w*.024),
      Expanded(child: Align(alignment:Alignment.centerLeft, child:label(title,w*.051))),
      SizedBox(width: options == null ? w*.22 : w*.31, height:w*.087,
        child:options == null ? Semantics(toggled:value,child:press(title,()=>change(!value),control))
        : PopupMenuButton<bool>(tooltip:title, color:panel,initialValue:value,
          onSelected:change,itemBuilder:(_)=>[
            for(final v in [false,true]) PopupMenuItem(value:v,child:Text(options[v?1:0])),
          ],child:control)),
    ]);
  }

  Widget _settingsList(BuildContext context, double w) {
    final linked = game.session.linked;
    final remove = t('계정 삭제', 'Delete account');
    final rows = [
      row(w, const Rect.fromLTRB(582,900,625,941), t('배경 음악','Music'), 'music', game.music),
      row(w, const Rect.fromLTRB(583,956,624,994), t('효과음','Sound'), 'sound', game.sound),
      row(w, const Rect.fromLTRB(578,1007,629,1050), t('진동','Haptics'), 'vibration', game.vibration),
      row(w, const Rect.fromLTRB(582,1061,625,1103), t('언어','Language'), 'english', game.english,
        options: ['한국어','English']),
      press(t('이메일 연동', 'Link email'), () => game.session.manage(context), Row(children: [
        Icon(Icons.mail_outline, size: w*.082, color: cream),
        SizedBox(width: w*.024),
        Expanded(child: Align(alignment: Alignment.centerLeft,
          child: label(t('이메일 연동', 'Email'), w*.051))),
        SizedBox(width: w*.31, height: w*.087, child: frame(Center(
          child: label(linked ? t('연동 완료', 'Linked') : t('연동하기', 'Link'),
            w*.044, linked ? cyan : amber)), pad: 6)),
      ])),
      press(remove, () => _openAccountDeletion(context, game), Row(children: [
        Icon(Icons.delete_outline, size: w*.082, color: red),
        SizedBox(width: w*.024),
        Expanded(child: Align(alignment: Alignment.centerLeft, child: label(remove, w*.051, red))),
        Icon(Icons.chevron_right, color: red, size: w*.065),
      ])),
    ];
    return LayoutBuilder(builder: (context, box) {
      // Show five settings initially, with the sixth just below the fold.
      final extent = math.max(48.0, box.maxHeight / 5);
      return ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: RawScrollbar(
          controller: _scroll, thumbVisibility: true, thumbColor: amber, thickness: 3,
          child: ListView.builder(
            controller: _scroll, padding: EdgeInsets.symmetric(horizontal: w*.036),
            itemCount: rows.length, itemExtent: extent,
            itemBuilder: (_, index) => DecoratedBox(
              decoration: BoxDecoration(border: index == 0 ? null :
                const Border(top: BorderSide(color: steelLine))),
              child: rows[index],
            ),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable:game,builder:(_,__) =>
    Portrait(game, (w,h)=>Column(children:[
      SizedBox(height:w*.21, child:Stack(fit:StackFit.expand,children:[
        tile(game.atlas,const Rect.fromLTRB(518,773,1019,877),fit:BoxFit.fill),
        if(game.english) Center(child:SizedBox(width:w*.34,height:w*.11,child:frame(Center(child:label('Settings',w*.054))))),
        Align(alignment: Alignment.centerLeft, child:SizedBox(width:w*.19,height:w*.2,
          child:press(t('돌아가기','Back'),()=>Navigator.pop(context),const SizedBox.expand()))),
      ])),
      SizedBox(height:w*.61 + (h-w*1.49)*.62, child:Stack(fit:StackFit.expand,children:[
        Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          SizedBox(width:w*.09,child:tile(game.atlas,const Rect.fromLTRB(518,877,544,1177),fit:BoxFit.fill)),
          const Spacer(),
          SizedBox(width:w*.09,child:tile(game.atlas,const Rect.fromLTRB(994,877,1018,1177),fit:BoxFit.fill)),
        ]),
        Padding(padding: EdgeInsets.symmetric(horizontal: w*.052),
          child: frame(_settingsList(context, w))),
      ])),
      Expanded(child:SizedBox(width:w,child:tile(game.atlas,const Rect.fromLTRB(518,1180,1019,1454),fit:BoxFit.fill))),
      if (adMobEnabled) TextButton(onPressed: () async {
        final message = await showAdPrivacyOptions();
        if (message != null && context.mounted) {
          await popup(context, t('광고 개인정보', 'Ad privacy'), Text(message));
        }
      }, child: Text(t('광고 개인정보', 'Ad privacy'), style: const TextStyle(color: cyan))),
      Padding(padding:EdgeInsets.symmetric(vertical:w*.014,horizontal:w*.045), child:SizedBox(
        height:w*.138,child:Row(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Expanded(child:artButton(game,const Rect.fromLTRB(540,1455,757,1525),'고객 지원','Help',() =>
            popup(context,t('고객 지원','Help'),Text(t('아군을 누르면 사거리가 표시되고, 드래그하면 이동합니다.\n\n아래 목록에서 같은 종류와 등급의 아군 3기를 선택한 뒤 조합을 누르세요.\n\n배경 음악이 들리지 않으면 기기 음량과 브라우저의 소리 권한을 확인하세요.\n\n이메일을 연동하면 닉네임과 최고 기록이 계정에 저장됩니다.\n\n글꼴  배달의민족 도현 · SIL OFL 1.1',
              'Tap an ally to see range. Drag to move. Select three matching portraits of the same rank and tap Merge.\n\nCheck device volume and browser sound permissions for music. Link your email to sync your nickname and best run.\n\nFont  Do Hyeon · SIL OFL 1.1'))),icon:Icons.headset)),
          SizedBox(width:w*.022),
          Expanded(child: button(t('개인정보', 'Privacy'), () {
            game.tap();
            _showPrivacy(context, game);
          }, icon: Icons.lock_outline, size: w * .049)),
        ]))),
    ])));
}
const steelLine = Color(0xff976d54);


Widget sizeGuide(GameData game) => Column(children: [
  label(EnemySize.values.map((size) => size.label(game)).join(' / '), 16, amber),
  for (final type in [DamageType.concussive, DamageType.explosive])
    label('${type.label(game)}  ${EnemySize.values.map((size) => '${(type.multiplier(size)*100).round()}%').join(' / ')}', 15),
  label(game.t('표준형과 관통형은 모든 크기에 100%',
      'Normal and piercing deal 100% to all sizes'), 15),
]);
