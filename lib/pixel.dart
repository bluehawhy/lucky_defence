part of 'main.dart';

class Portrait extends StatelessWidget {
  const Portrait(this.body, {this.footer, super.key});
  final Widget Function(double w, double h) body;
  final Widget? footer;

  Widget viewport(BuildContext context, BoxConstraints box) {
    final maxWidth = footer == null
        ? math.max(315.0, box.maxHeight * .69)
        : math.max(280.0, box.maxHeight / 1.49);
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
    final protectFooter = footer != null && kIsWeb &&
        Theme.of(context).platform == TargetPlatform.iOS;
    return Scaffold(body: SafeArea(
      minimum: protectFooter ? const EdgeInsets.only(bottom: 34) : EdgeInsets.zero,
      child: footer == null ? content : Column(children: [
        Expanded(child: content),
        footer!,
      ]),
    ));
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
