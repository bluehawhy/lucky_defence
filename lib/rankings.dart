part of 'main.dart';

class _Standing {
  const _Standing(this.id, this.nickname, this.rank, this.wave, this.seconds);
  final int id, rank, wave, seconds;
  final String? nickname;

  factory _Standing.fromJson(Map<String, dynamic> json) => _Standing(
    json['playerId'] as int, json['nickname'] as String?, json['rank'] as int,
    json['wave'] as int, json['seconds'] as int,
  );
}

class _Rankings extends StatefulWidget {
  const _Rankings(this.game);
  final GameData game;

  @override
  State<_Rankings> createState() => _RankingsState();
}

class _RankingsState extends State<_Rankings> {
  GameData get game => widget.game;
  String t(String ko, String en) => game.t(ko, en);
  List<_Standing> entries = const [];
  _Standing? mine;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      await game.syncProfile();
      if (!mounted || !game._ownsProfile) return;
      final data = await game.session._post('rankings');
      if (!mounted) return;
      final rows = (data['entries'] as List).cast<Map<String, dynamic>>();
      entries = rows.map(_Standing.fromJson).toList();
      final me = data['me'] as Map<String, dynamic>?;
      mine = me == null ? null : _Standing.fromJson(me);
    } catch (_) {
      error = game.session.linked
          ? t('순위를 불러오지 못했어요.', 'Could not load rankings.')
          : t('이메일을 다시 연동해 주세요.', 'Please link your email again.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void refresh() {
    setState(() { loading = true; error = null; });
    load();
  }

  Widget row(_Standing entry) {
    final own = mine?.id == entry.id;
    final medal = switch (entry.rank) {
      1 => amber,
      2 => const Color(0xffcfdaff),
      3 => const Color(0xffffa671),
      _ => cream,
    };
    return ColoredBox(
      color: own ? const Color(0xff204054) : Colors.transparent,
      child: Row(children: [
        SizedBox(width: 42, child: label('${entry.rank}', 20, medal)),
        Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.nickname ?? t('수호대장', 'Captain'),
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 16, color: own ? cyan : cream)),
            label('#${entry.id}${own ? t(" · 나", " · Me") : ""}', 12, own ? cyan : Colors.white60),
          ])),
        SizedBox(width: 46, child: label('${entry.wave}', 17)),
        SizedBox(width: 64, child: label(clock(entry.seconds.toDouble()), 16)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: game,
    builder: (_, __) => game.session.linked ? _buildLinked(context) :
      Text(t('게스트 상태에서는 순위를 조회할 수 없습니다.', 'Rankings require a linked account.')),
  );

  Widget _buildLinked(BuildContext context) {
    if (loading) {
      return const Padding(padding: EdgeInsets.all(24),
        child: CircularProgressIndicator(color: amber));
    }
    if (error != null) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text(error!, textAlign: TextAlign.center),
        if (game.session.linked) TextButton(onPressed: refresh,
          child: Text(t('다시 시도', 'Retry'))),
      ]);
    }
    final me = mine;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      frame(Row(children: [
        tile(game.atlas, const Rect.fromLTRB(557,505,599,541), side: 34),
        const SizedBox(width: 8),
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
          label(me == null ? t('아직 기록이 없어요', 'No record yet')
              : t('내 순위  ${me.rank}위', 'My rank  #${me.rank}'), 20, cyan),
          const SizedBox(height: 2),
          label(me == null ? t('첫 전투에 도전해 보세요!', 'Play your first battle!')
              : 'WAVE ${me.wave}   ·   ${clock(me.seconds.toDouble())}', 16),
        ])),
        IconButton(onPressed: refresh, tooltip: t('새로고침', 'Refresh'),
          icon: const Icon(Icons.refresh, color: cream)),
      ]), trim: cyan, fill: bg),
      const SizedBox(height: 12),
      label(t('TOP 100  ·  도달 웨이브 → 생존 시간', 'TOP 100  ·  Wave, then survival time'), 15, amber),
      const SizedBox(height: 10),
      Row(children: [
        SizedBox(width: 42, child: label(t('순위', 'Rank'), 14)),
        Expanded(child: Align(alignment: Alignment.centerLeft, child: label(t('닉네임', 'Player'), 14))),
        SizedBox(width: 46, child: label('WAVE', 14)),
        SizedBox(width: 64, child: label(t('시간', 'Time'), 14)),
      ]),
      const Divider(color: steelLine),
      if (entries.isEmpty)
        Padding(padding: const EdgeInsets.all(16),
          child: Text(t('아직 등록된 기록이 없어요.', 'No scores yet.')))
      else
        SizedBox(height: math.min(MediaQuery.sizeOf(context).height * .42, entries.length * 54.0),
          child: ListView.builder(
            primary: false, itemExtent: 54, itemCount: entries.length,
            itemBuilder: (_, i) => row(entries[i]),
          )),
    ]);
  }
}
