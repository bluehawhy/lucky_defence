part of 'main.dart';

class Portrait extends StatelessWidget {
  const Portrait(this.game, this.body,
      {this.loading = false, this.onGuideVisibilityChanged, super.key});
  final GameData game;
  final Widget Function(double w, double h) body;
  final bool loading;
  final ValueChanged<bool>? onGuideVisibilityChanged;

  Widget viewport(BuildContext context, BoxConstraints box) {
    final maxWidth = math.max(280.0, box.maxHeight / 1.49);
    final w = math.min(530.0, math.min(box.maxWidth, maxWidth));
    final h = math.min(w * 2.24, math.max(box.maxHeight, w * 1.49));
    return Center(child: SingleChildScrollView(
      child: SizedBox(width: w, height: h, child: body(w, h)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final content = LayoutBuilder(builder: viewport);
    // An iOS web view can report zero inset even with the home indicator visible.
    // SafeArea takes the larger of this minimum and the system inset.
    final protectFooter = kIsWeb &&
        Theme.of(context).platform == TargetPlatform.iOS;
    return Scaffold(body: SafeArea(
      minimum: protectFooter ? const EdgeInsets.only(bottom: 34) : EdgeInsets.zero,
      child: Column(children: [
        Expanded(child: content),
        _HeroBanner(game, loading: loading, onGuideVisibilityChanged: onGuideVisibilityChanged),
      ]),
    ));
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner(this.game, {required this.loading, this.onGuideVisibilityChanged});
  final GameData game;
  final bool loading;
  final ValueChanged<bool>? onGuideVisibilityChanged;

  Future<void> showHeroes(BuildContext context) async {
    game.tap();
    final t = game.t;
    onGuideVisibilityChanged?.call(true);
    try {
      await popup(context, t('영웅 ${heroes.length}종', '${heroes.length} heroes'), Column(children: [
        Text(t('전투 시작 시 한 명이 12시에 배치됩니다. 소환 및 조합 대상에서 제외됩니다.',
            'One hero guards the north at the start. Heroes cannot be summoned or merged.')),
        for (final hero in heroes) ListTile(
          leading: characterTile(game.character(hero.spriteId), side: 45),
          title: Text(heroName(game, hero)),
          subtitle: Text('${heroAttackLabel(game, hero)}\n${ability(game, hero)}')),
      ]));
    } finally {
      onGuideVisibilityChanged?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = game.t;
    final title = t('영웅 ${heroes.length}종 능력 보기', 'Explore all ${heroes.length} heroes');
    final banner = DecoratedBox(decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xff182758), Color(0xff492569), Color(0xff25204d)]),
      border: Border(top: BorderSide(color: Color(0xff8262b3), width: 2)),
    ), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(children: [
        label(t('광고', 'AD'), 12, const Color(0xffdac8f7)),
        const SizedBox(width: 8),
        if (loading)
          const Icon(Icons.shield, color: amber, size: 32)
        else
          for (final hero in heroes.take(2))
            characterTile(game.character(hero.spriteId), side: 42),
        const SizedBox(width: 6),
        Expanded(child: label(title, 18, amber)),
        if (!loading) const Icon(Icons.chevron_right, color: amber),
      ])));
    return SizedBox(height: 54, width: 530,
      child: loading ? banner : press(title, () => showHeroes(context), banner));
  }
}

Widget label(String s, [double size = 18, Color color = cream]) =>
  FittedBox(fit: BoxFit.scaleDown, child: Text(s, maxLines: 1,
    style: TextStyle(fontSize: size, color: color, height: 1.12,
      shadows: const [Shadow(color: Color(0xaa140d23), offset: Offset(0,1))])));

Widget tile(ui.Image image, Rect src, {double? side, BoxFit fit = BoxFit.contain,
    FilterQuality quality = FilterQuality.low}) =>
    CustomPaint(size: side == null ? Size.infinite : Size.square(side),
      painter: _Slice(image, src, fit, quality));

class _Slice extends CustomPainter {
  const _Slice(this.image, this.src, this.fit, this.quality);
  final ui.Image image;
  final Rect src;
  final BoxFit fit;
  final FilterQuality quality;
  @override
  void paint(Canvas canvas, Size size) {
    final sizes = applyBoxFit(fit, src.size, size);
    canvas.drawImageRect(image, Alignment.center.inscribe(sizes.source, src),
      Alignment.center.inscribe(sizes.destination, Offset.zero & size),
      Paint()..filterQuality = quality);
  }
  @override
  bool shouldRepaint(_Slice old) => old.image != image || old.src != src ||
      old.fit != fit || old.quality != quality;
}

const enemyPortrait = Rect.fromLTRB(1675,140,2120,620);

Rect imageBounds(ui.Image image) =>
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());

Widget characterTile(ui.Image image, {double? side}) =>
    tile(image, imageBounds(image), side: side);

class _Frame extends CustomPainter {
  const _Frame(this.fill, this.trim);
  final Color fill, trim;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    void layer(double d, Color color) {
      final r = size.width - d, b = size.height - d;
      final c = math.max(2.0, 9 - d);
      final k = c * .5;
      final path = Path()..moveTo(d+c,d)..lineTo(r-c,d)..lineTo(r-c,d+k)
        ..lineTo(r-k,d+k)..lineTo(r-k,d+c)..lineTo(r,d+c)
        ..lineTo(r,b-c)..lineTo(r-k,b-c)..lineTo(r-k,b-k)
        ..lineTo(r-c,b-k)..lineTo(r-c,b)..lineTo(d+c,b)
        ..lineTo(d+c,b-k)..lineTo(d+k,b-k)..lineTo(d+k,b-c)
        ..lineTo(d,b-c)..lineTo(d,d+c)..lineTo(d+k,d+c)
        ..lineTo(d+k,d+k)..lineTo(d+c,d+k)..close();
      canvas.drawPath(path, paint..color = color);
    }
    layer(0, const Color(0xff0c081a));
    layer(2, trim);
    layer(4, const Color(0xff4e3038));
    layer(5, Color.lerp(trim, fill, .55)!);
    layer(6, fill);
  }
  @override
  bool shouldRepaint(_Frame old) => fill != old.fill || trim != old.trim;
}

Widget frame(Widget child, {Color fill = panel, Color trim = amber, double pad = 10}) =>
    CustomPaint(painter: _Frame(fill,trim), child: Padding(padding: EdgeInsets.all(pad), child: child));

Widget press(String title, VoidCallback action, Widget child) =>
  Semantics(button: true, label: title, excludeSemantics: true, child: Material(
    type: MaterialType.transparency, child: InkWell(onTap: action,
      splashColor: const Color(0x44ffe599), child: child)));

Widget button(String title, VoidCallback action, {bool gold = false, IconData? icon, double size = 19}) =>
    press(title, action, frame(Center(child: FittedBox(fit: BoxFit.scaleDown,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, color: gold ? bg : cream, size: size+3), const SizedBox(width: 6)],
        label(title, size, gold ? bg : cream),
      ]))), fill: gold ? const Color(0xffffbe4e) : panel,
        trim: gold ? const Color(0xffffe7a3) : amber, pad: 9));

Widget artButton(GameData data, Rect area, String ko, String en, VoidCallback onTap,
    {bool gold = false, IconData? icon}) => data.english
      ? button(en, onTap, gold: gold, icon: icon, size: gold ? 23 : 18)
      : press(ko, onTap, tile(data.atlas, area, fit: BoxFit.fill));

Widget meter(double value, Color color) => Container(
  decoration: BoxDecoration(color: bg, border: Border.all(color: const Color(0xffd5aa62))),
  padding: const EdgeInsets.all(2),
  child: FractionallySizedBox(alignment: Alignment.centerLeft,
    widthFactor: value.clamp(0.0,1.0).toDouble(),
    child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color.lerp(color, Colors.white, .5)!, color, Color.lerp(color,bg,.25)!])))));

Future<void> popup(BuildContext context, String title, Widget content) => showDialog<void>(
  context: context, builder: (ctx) => Dialog(
    backgroundColor: Colors.transparent, insetPadding: const EdgeInsets.all(14),
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 440),
      child: frame(Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [const SizedBox(width: 46), Expanded(child: label(title, 23, amber)),
          IconButton(onPressed: () => Navigator.pop(ctx), icon: const Icon(Icons.close, color: cream))]),
        Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(8), child: content)),
      ])))));
