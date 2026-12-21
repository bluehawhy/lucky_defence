part of 'main.dart';

const heroSpot = Offset(.5,.269);

// Coordinates follow the middle of the cobblestone loop, measured on the square art.
Offset onRoad(double progress) {
  const corners = [
    Offset(.5,.107), Offset(.909,.455), Offset(.5,.826),
    Offset(.091,.455), Offset(.5,.107),
  ];
  final scaled = (progress % 1) * 4;
  final i = scaled.floor();
  return Offset.lerp(corners[i], corners[i+1], scaled-i)!;
}

class Bolt {
  const Bolt(this.from,this.to,this.color);
  final Offset from,to;
  final Color color;
}

class FadingEnemy {
  FadingEnemy(this.progress, this.boss) : at = DateTime.now();
  final double progress;
  final bool boss;
  final DateTime at;
}

class FieldPainter extends CustomPainter {
  FieldPainter(this.game,this.hero,this.allies,this.enemies,this.bolts,
    this.selected,this.marked,this.motion,this.fadingEnemies,this.fadeMotion) : super(repaint:Listenable.merge([motion, fadeMotion]));
  final GameData game;
  final Hero hero;
  final List<Defender> allies;
  final List<Invader> enemies;
  final List<Bolt> bolts;
  final int selected;
  final Set<int> marked;
  final Animation<double> motion;
  final Animation<double> fadeMotion;
  final List<FadingEnemy> fadingEnemies;
  final ink = Paint();

  void sprite(Canvas canvas, ui.Image sheet, Rect src, Offset center, double extent,
      {bool flip=false, double opacity=1}) {
    final scale = extent / math.max(src.width,src.height);
    final target = Rect.fromCenter(center:Offset.zero,width:src.width*scale,height:src.height*scale);
    canvas.save();
    canvas.translate(center.dx,center.dy);
    if (flip) canvas.scale(-1,1);
    canvas.drawImageRect(sheet,src,target,Paint()..filterQuality=FilterQuality.low..color=Colors.white.withValues(alpha: opacity));
    canvas.restore();
  }

  void bar(Canvas c,Offset center,double width,double ratio,Color color) {
    final rect = Rect.fromCenter(center:center,width:width,height:4);
    c.drawRect(rect.inflate(1),ink..color=bg);
    c.drawRect(Rect.fromLTWH(rect.left,rect.top,width*ratio,rect.height),ink..color=color);
  }

  @override
  void paint(Canvas c,Size size) {
    final w=size.width;
    final heroAt=heroSpot*w;
    final phase=motion.value;
    final extent = w * _allyExtent(allies.length);
    if (selected>=0 && selected<allies.length) {
      final unit=allies[selected];
      c.drawCircle(unit.position*w,unit.range*w,ink..color=cyan.withValues(alpha:.09));
      c.drawCircle(unit.position*w,unit.range*w,Paint()..color=cyan..style=PaintingStyle.stroke..strokeWidth=1.35);
    }
    final heroImage = game.character(hero.spriteId);
    sprite(c, heroImage, imageBounds(heroImage), heroAt, w*.123);
    sprite(c,game.atlas,const Rect.fromLTRB(246,1005,273,1026),heroAt-Offset(0,w*.083),w*.06);
    for(final enemy in enemies) {
      final p=enemy.progress - (1-phase)*enemy.step;
      final at=onRoad(p)*w;
      final h=w*(enemy.boss ? .123 : .082);
      sprite(c,game.cast,enemyPortrait,at,h,flip:p<.25 || p>.75);
      final healthAt = at - Offset(0, h*.55);
      bar(c, healthAt, h*.70, enemy.hp / enemy.maxHp, enemy.boss ? amber : red);
      if (enemy.shield > 0) {
        bar(c, healthAt - const Offset(0, 5), h*.70, enemy.shield / enemy.maxShield, cyan);
      }
    }
    for (final enemy in fadingEnemies) {
      final age = DateTime.now().difference(enemy.at).inMilliseconds;
      final opacity = (1.0 - age / 1400).clamp(0.0, 1.0).toDouble();
      if (opacity > 0) {
        sprite(c, game.cast, enemyPortrait, onRoad(enemy.progress) * w,
          w * (enemy.boss ? .123 : .082), opacity: opacity,
          flip: enemy.progress < .25 || enemy.progress > .75);
      }
    }
    final order=List<int>.generate(allies.length,(i)=>i);
    if (order.remove(selected)) order.add(selected);
    for(final i in order) {
      final unit=allies[i];
      final at=unit.position*w;
      if(marked.contains(i)||i==selected) {
        c.drawOval(Rect.fromCenter(center:at+Offset(0,extent*.29),width:extent*.91,height:extent*.37),
          Paint()..color=(i==selected?cyan:amber)..style=PaintingStyle.stroke..strokeWidth=2);
      }
      final image = game.character(unit.type.spriteId);
      c.save();
      c.translate(at.dx, at.dy);
      if (at.dx < w * .5) c.scale(-1, 1);
      c.translate(-extent / 2, -extent / 2);
      _RankedSprite(image, unit.rank).paint(c, Size.square(extent));
      c.restore();
      bar(c,at-Offset(0,extent*.54),extent*.56,1,
        unit.rank.color);
    }
    if(phase<1) {
      for (final bolt in bolts) {
        final p = Offset.lerp(bolt.from,bolt.to,phase)!*w;
        final tail=Offset.lerp(bolt.from,bolt.to,math.max(0.0,phase-.17))!*w;
        c.drawLine(tail,p,ink..color=bolt.color..strokeWidth=3);
        c.drawCircle(p,4,ink..color=bolt.color);
        c.drawCircle(p,2,ink..color=Colors.white);
        if(phase>.8) {
          for (int i=0;i<6;i++) {
            final ray=Offset.fromDirection(math.pi*i/3,w*.033);
            c.drawLine(p+ray*.5,p+ray,ink..color=amber..strokeWidth=2);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(FieldPainter oldDelegate) => true;
}

class _MergeBurst extends CustomPainter {
  const _MergeBurst(this.position, this.color, this.progress);
  final Offset position;
  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final center = position * w;
    final spread = Curves.easeOutCubic.transform(progress);
    final fade = 1 - progress;
    final ink = Paint()..isAntiAlias = false;
    canvas.drawCircle(center, w * (.025 + spread * .10), ink
      ..color = color.withValues(alpha: fade * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .012 * fade);
    ink.style = PaintingStyle.fill;
    for (var i = 0; i < 12; i++) {
      final ray = Offset.fromDirection(i * math.pi / 6);
      final p = center + ray * w * (.045 + spread * (i.isEven ? .105 : .065));
      final pixel = w * .009 * fade;
      ink.color = (i.isEven ? cream : color).withValues(alpha: fade);
      canvas.drawRect(Rect.fromCenter(center: p, width: pixel * 3, height: pixel), ink);
      canvas.drawRect(Rect.fromCenter(center: p, width: pixel, height: pixel * 3), ink);
    }
  }

  @override
  bool shouldRepaint(_MergeBurst old) =>
      position != old.position || color != old.color || progress != old.progress;
}

class _StarField extends CustomPainter {
  @override
  void paint(Canvas canvas,Size size) {
    final paint = Paint()..isAntiAlias = false;
    canvas.drawRect(Offset.zero & size,paint..color=const Color(0xff080d45));
    final random = math.Random(187);
    for(int i=0;i<180;i++) {
      final p = Offset(random.nextDouble()*size.width,random.nextDouble()*size.height);
      final r = i%8==0 ? 2.0 : 1.0;
      canvas.drawRect(Rect.fromLTWH(p.dx,p.dy,r,r),paint..color=i%8==0 ? cream : const Color(0xff848bc5));
    }
  }
  @override
  bool shouldRepaint(_StarField old) => false;
}
