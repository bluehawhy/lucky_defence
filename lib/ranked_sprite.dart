part of 'main.dart';

// Field and guide share a 32-unit canvas. Decorations do not affect hit boxes.
class _RankedSprite extends CustomPainter {
  const _RankedSprite(this.image, this.rank);
  final ui.Image image;
  final Rank rank;

  static final _edges = [
    for (final r in Rank.values)
      ColorFilter.mode(r.color, BlendMode.srcIn),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final extent = size.shortestSide;
    final accent = rank.color;
    final bright = Color.lerp(accent, Colors.white, .72)!;
    final ink = Paint()..isAntiAlias = false;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(extent / 32);
    final src = imageBounds(image);
    final dst = Alignment.center.inscribe(
      applyBoxFit(BoxFit.contain, src.size, const Size.square(32)).destination,
      const Rect.fromLTWH(-16, -16, 32, 32),
    );

    void pixel(double x, double y, double w, double h, Color color) {
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), ink..color = color);
    }

    void spark(double x, double y) {
      pixel(x - 1, y - 3, 2, 6, accent);
      pixel(x - 3, y - 1, 6, 2, accent);
      pixel(x - 1, y - 1, 2, 2, bright);
    }

    if (rank.index >= Rank.unique.index) {
      // Back fins grow into feathered wings and finally a pair of flame fans.
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.scale(side, 1);
        final count = rank.index - Rank.rare.index;
        for (var i = 0; i < count; i++) {
          final x = 12.0 + count - i;
          final y = -6.0 - count + i * 4;
          pixel(x - 5, y + 1, 6, 4, bg);
          pixel(x - 5, y, 6, 3, accent);
          pixel(x - 1, y - 2, 3, 4, accent);
          pixel(x, y - 2, 2, 2, bright);
        }
        canvas.restore();
      }
    }

    final brush = Paint()..filterQuality = FilterQuality.low;
    if (rank != Rank.common) {
      brush.colorFilter = _edges[rank.index];
      final rim = rank.index >= Rank.epic.index ? 1.35 : .9;
      canvas.drawImageRect(image, src, dst.inflate(rim), brush);
      brush.colorFilter = null;
    }
    canvas.drawImageRect(image, src, dst, brush);

    if (rank.index >= Rank.rare.index) {
      pixel(-11, 9, 3, 3, accent);
      pixel(10, 8, 3, 3, accent);
    }
    if (rank.index >= Rank.hidden.index) {
      spark(-12, -9);
      spark(12, -8);
    }
    if (rank.index >= Rank.epic.index) {
      spark(-9, 10);
      spark(10, 11);
    }
    if (rank == Rank.legendary || rank == Rank.mythic) {
      final jewel = rank == Rank.mythic ? amber : bright;
      pixel(-6, -13, 12, 4, bg);
      pixel(-5, -13, 10, 3, jewel);
      pixel(-6, -15, 3, 4, jewel);
      pixel(3, -15, 3, 4, jewel);
      pixel(-1.5, -16, 3, 5, jewel);
      pixel(-1, -13, 2, 2, rank == Rank.mythic ? red : accent);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RankedSprite old) => old.image != image || old.rank != rank;
}

Widget _rankPortrait(GameData game, AllySpec unit, Rank rank, {double? side}) =>
    CustomPaint(
      size: side == null ? Size.infinite : Size.square(side),
      painter: _RankedSprite(game.character(unit.spriteId), rank),
    );
