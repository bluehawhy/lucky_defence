import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';

void main() => runApp(const LuckyDefense());

class LuckyDefense extends StatelessWidget {
  const LuckyDefense({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: '운명 방어대',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF080D18),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF65DDF5),
            brightness: Brightness.dark,
          ),
        ),
        home: const GameScreen(),
      );
}

enum Rank { common, rare, epic, legendary }

extension RankData on Rank {
  String get label => switch (this) {
        Rank.common => '일반',
        Rank.rare => '희귀',
        Rank.epic => '영웅',
        Rank.legendary => '전설',
      };
  Color get color => switch (this) {
        Rank.common => const Color(0xFFAAB8CC),
        Rank.rare => const Color(0xFF62CFFF),
        Rank.epic => const Color(0xFFC393FF),
        Rank.legendary => const Color(0xFFFFD16F),
      };
  int get power => switch (this) {
        Rank.common => 8,
        Rank.rare => 18,
        Rank.epic => 42,
        Rank.legendary => 100,
      };
}

class Defender {
  Defender(this.name, this.icon, this.color, this.rank);
  final String name, icon;
  final Color color;
  final Rank rank;
  int level = 1;
  int get damage => rank.power * level;
}

class Invader {
  Invader(this.hp, this.maxHp, this.boss);
  double hp, maxHp, progress = 0;
  final bool boss;
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  static const pool = <(String, String, Color)>[
    ('별빛 궁수', '➶', Color(0xFF78D9FF)),
    ('수정 수호자', '⬟', Color(0xFF80F0D0)),
    ('달무리 마도사', '✦', Color(0xFFC9A0FF)),
    ('황혼 검사', '⚔', Color(0xFFFF9C83)),
    ('태양 정령', '☼', Color(0xFFFFD36B)),
  ];
  final random = math.Random();
  final defenders = <Defender>[];
  final invaders = <Invader>[];
  Timer? timer;
  int coins = 120, wave = 1, core = 20, kills = 0;
  int spawned = 0, spawnTicks = 0, attackTicks = 0;
  bool active = false, lost = false;
  String notice = '랜덤 소환으로 첫 방어 유닛을 배치하세요.';

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void summon() {
    if (coins < 20 || defenders.length >= 8) {
      setState(() => notice = coins < 20 ? '코인이 부족합니다.' : '방어 유닛이 가득 찼습니다.');
      return;
    }
    setState(() {
      coins -= 20;
      final roll = random.nextDouble();
      final rank = roll < .012 ? Rank.legendary : roll < .09 ? Rank.epic : roll < .32 ? Rank.rare : Rank.common;
      final pick = pool[random.nextInt(pool.length)];
      defenders.add(Defender(pick.$1, pick.$2, pick.$3, rank));
      notice = rank.label + ' ' + pick.$1 + ' 소환 성공!';
    });
  }

  void upgrade() {
    if (defenders.isEmpty || coins < 35) {
      setState(() => notice = defenders.isEmpty ? '먼저 유닛을 소환하세요.' : '강화에는 코인 35개가 필요합니다.');
      return;
    }
    setState(() {
      coins -= 35;
      final unit = defenders.reduce((a, b) => a.damage < b.damage ? a : b);
      unit.level++;
      notice = unit.name + ' 레벨 ' + unit.level.toString() + ' 강화!';
    });
  }

  void beginWave() {
    if (lost) return;
    setState(() {
      active = true;
      spawned = 0;
      spawnTicks = 0;
      notice = '제' + wave.toString() + ' 웨이브 시작!';
    });
    timer ??= Timer.periodic(const Duration(milliseconds: 450), (_) => tick());
  }

  void tick() {
    if (!mounted || !active || lost) return;
    setState(() {
      spawnTicks++;
      attackTicks++;
      final total = 7 + wave * 2;
      if (spawned < total && spawnTicks >= 4) {
        spawnTicks = 0;
        final boss = wave >= 3 && spawned == total - 1;
        final hp = (36 + wave * 15) * (boss ? 5 : 1);
        invaders.add(Invader(hp.toDouble(), hp.toDouble(), boss));
        spawned++;
      }
      for (final enemy in invaders) {
        enemy.progress += enemy.boss ? .0032 : .0048;
      }
      for (final enemy in invaders.where((e) => e.progress >= 1).toList()) {
        invaders.remove(enemy);
        core--;
        notice = '적이 방어선을 통과했습니다!';
      }
      if (core <= 0) {
        core = 0;
        lost = true;
        active = false;
        notice = '방어선이 무너졌습니다.';
      }
      if (attackTicks >= 2 && defenders.isNotEmpty && invaders.isNotEmpty) {
        attackTicks = 0;
        final target = invaders.first;
        target.hp -= defenders.fold<int>(0, (sum, unit) => sum + unit.damage);
        if (target.hp <= 0) {
          invaders.remove(target);
          kills++;
          coins += target.boss ? 32 : 9;
          notice = target.boss ? '보스 처치! 코인 +32' : '적 처치! 코인 +9';
        }
      }
      if (spawned >= total && invaders.isEmpty && active) {
        active = false;
        wave++;
        coins += 25;
        notice = '웨이브 방어 성공! 보너스 코인 +25';
      }
    });
  }

  void reset() {
    timer?.cancel();
    setState(() {
      defenders.clear();
      invaders.clear();
      coins = 120;
      wave = 1;
      core = 20;
      kills = 0;
      spawned = 0;
      active = false;
      lost = false;
      timer = null;
      notice = '새로운 작전이 준비됐습니다.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(children: [
              header(),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 2, 18, 14),
                  children: [
                    status(),
                    const SizedBox(height: 12),
                    field(width),
                    const SizedBox(height: 10),
                    message(),
                    const SizedBox(height: 14),
                    Row(children: [
                      const Text('방어 유닛', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(width: 7),
                      Text(defenders.length.toString() + '/8', style: const TextStyle(color: Color(0xFF8290A8))),
                      const Spacer(),
                      const Text('등급이 높을수록 강력합니다', style: TextStyle(fontSize: 10, color: Color(0xFF8290A8))),
                    ]),
                    const SizedBox(height: 8),
                    roster(),
                    const SizedBox(height: 12),
                    commands(),
                    const SizedBox(height: 10),
                    const Text('소환 확률  일반 68% · 희귀 23% · 영웅 7.8% · 전설 1.2%',
                        textAlign: TextAlign.center, style: TextStyle(fontSize: 9, color: Color(0xFF71819A))),
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget header() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: const LinearGradient(colors: [Color(0xFF53D8FB), Color(0xFF8678FF)])),
            child: const Icon(Icons.auto_awesome, color: Color(0xFF07111F)),
          ),
          const SizedBox(width: 11),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('운명 방어대', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            Text('LUCKY DEFENSE  ·  2D SURVIVAL', style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: Color(0xFF8290A8))),
          ])),
          IconButton(onPressed: reset, icon: const Icon(Icons.refresh_rounded)),
        ]),
      );

  Widget status() => Row(children: [
        stat(Icons.auto_awesome, 'WAVE', wave.toString(), const Color(0xFF79DFFF)),
        const SizedBox(width: 8),
        stat(Icons.favorite_rounded, 'CORE', '$core/20', const Color(0xFFFF7189)),
        const SizedBox(width: 8),
        stat(Icons.circle, 'COIN', coins.toString(), const Color(0xFFFFCF70)),
      ]);

  Widget stat(IconData icon, String label, String value, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
          decoration: panel(),
          child: Row(children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 7),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF8290A8), letterSpacing: 1)),
              Text(value, style: TextStyle(fontSize: 16, color: color, fontWeight: FontWeight.w800)),
            ]),
          ]),
        ),
      );

  Widget field(double width) => Container(
        height: math.max(260, math.min(340, width * .72)),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: const Color(0xFF25354C)), boxShadow: const [BoxShadow(color: Color(0x3300C8FF), blurRadius: 24)]),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          Positioned.fill(child: CustomPaint(painter: FieldPainter(defenders, invaders, wave))),
          Positioned(left: 13, top: 12, child: tag('SECTOR 07', const Color(0xFF6CDCF5))),
          Positioned(right: 13, top: 12, child: tag(active ? 'WAVE IN PROGRESS' : 'DEFENSE LINE', const Color(0xFFAAB8CC))),
          Positioned(left: 14, right: 14, bottom: 11, child: Row(children: [
            const Icon(Icons.flag_rounded, size: 14, color: Color(0xFFFF7189)),
            const SizedBox(width: 5),
            const Text('CORE', style: TextStyle(fontSize: 9, color: Color(0xFFFFA1B0))),
            const Spacer(),
            Text('적 ' + invaders.length.toString() + ' · 처치 ' + kills.toString(), style: const TextStyle(fontSize: 10, color: Color(0xFFBAC6D8))),
          ])),
          if (lost) Positioned.fill(child: Container(
            color: const Color(0xCC070B13),
            child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.shield_moon, size: 42, color: Color(0xFFFF7189)),
              const Text('방어 실패', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
              Text('처치 ' + kills.toString(), style: const TextStyle(color: Color(0xFFAAB6CA))),
            ])),
          )),
        ]),
      );

  Widget tag(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: const Color(0xCC0A1220), borderRadius: BorderRadius.circular(8), border: Border.all(color: color.withValues(alpha: .3))),
        child: Text(text, style: TextStyle(fontSize: 8, letterSpacing: 1, color: color, fontWeight: FontWeight.w800)),
      );

  Widget message() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: const Color(0xFF101A2B), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF23334A))),
        child: Row(children: [
          const Icon(Icons.bolt_rounded, size: 17, color: Color(0xFFFFD36B)),
          const SizedBox(width: 8),
          Expanded(child: Text(notice, style: const TextStyle(fontSize: 12, color: Color(0xFFD5DFED))),
        ]),
      );

  Widget roster() => defenders.isEmpty
      ? Container(height: 76, alignment: Alignment.center, decoration: panel(), child: const Text('아직 배치된 유닛이 없습니다', style: TextStyle(color: Color(0xFF76869E), fontSize: 12)))
      : Wrap(
          spacing: 8,
          runSpacing: 8,
          children: defenders.map((u) => Container(
            width: 88,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: const Color(0xFF111B2B), borderRadius: BorderRadius.circular(13), border: Border.all(color: u.rank.color.withValues(alpha: .65))),
            child: Column(children: [
              Text(u.icon, style: TextStyle(fontSize: 22, color: u.color)),
              Text(u.rank.label, style: TextStyle(fontSize: 9, color: u.rank.color, fontWeight: FontWeight.w800)),
              Text(u.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9)),
              Text('ATK ' + u.damage.toString() + ' · Lv.' + u.level.toString(), style: const TextStyle(fontSize: 8, color: Color(0xFF8D9DB3))),
            ]),
          )).toList(),
        );

  Widget commands() => Container(
        padding: const EdgeInsets.all(12),
        decoration: panel(),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('작전 명령', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: action(Icons.casino_rounded, '랜덤 소환', '20 코인', const Color(0xFF55D8F4), summon)),
            const SizedBox(width: 8),
            Expanded(child: action(Icons.upgrade_rounded, '최약 유닛 강화', '35 코인', const Color(0xFFC29AFF), upgrade)),
          ]),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, height: 48, child: FilledButton.icon(
            onPressed: lost ? reset : (active ? null : beginWave),
            icon: Icon(lost ? Icons.replay : (active ? Icons.hourglass_top : Icons.play_arrow_rounded)),
            label: Text(lost ? '다시 시작' : (active ? '웨이브 진행 중' : '웨이브 시작 · 보상 +25')),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E9CC0), foregroundColor: const Color(0xFF04111B), disabledBackgroundColor: const Color(0xFF26364A), disabledForegroundColor: const Color(0xFF9BAAC0), textStyle: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
          )),
        ]),
      );

  Widget action(IconData icon, String title, String sub, Color color, VoidCallback tap) => SizedBox(
        height: 58,
        child: OutlinedButton(
          onPressed: lost ? null : tap,
          style: OutlinedButton.styleFrom(foregroundColor: color, side: BorderSide(color: color.withValues(alpha: .45)), backgroundColor: color.withValues(alpha: .06), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)), padding: const EdgeInsets.symmetric(horizontal: 9)),
          child: Row(children: [
            Icon(icon, size: 19),
            const SizedBox(width: 7),
            Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
              Text(sub, style: const TextStyle(fontSize: 9, color: Color(0xFF9BAAC0))),
            ])),
          ]),
        ),
      );

  BoxDecoration panel() => BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(15), border: Border.all(color: const Color(0xFF233148)));
}

class FieldPainter extends CustomPainter {
  FieldPainter(this.defenders, this.invaders, this.wave);
  final List<Defender> defenders;
  final List<Invader> invaders;
  final int wave;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF13243A), Color(0xFF0A1422)]).createShader(rect));
    final grid = Paint()..color = const Color(0xFF89B6D0).withValues(alpha: .075)..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 28) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final laneY = size.height * .55;
    canvas.drawRect(Rect.fromLTWH(0, laneY - 20, size.width, 40), Paint()..color = const Color(0xFF243247).withValues(alpha: .7));
    final dash = Paint()..color = const Color(0xFF71849A).withValues(alpha: .3)..strokeWidth = 1.2;
    for (double x = 0; x < size.width; x += 22) {
      canvas.drawLine(Offset(x, laneY), Offset(x + 9, laneY), dash);
    }

    for (var i = 0; i < defenders.length; i++) {
      final unit = defenders[i];
      final col = i % 4;
      final row = i ~/ 4;
      final center = Offset(size.width * (.15 + col * .195), size.height * (row == 0 ? .26 : .82));
      final radius = 16.0 + math.min(5, unit.level * 1.2);
      canvas.drawCircle(center, radius + 8, Paint()..color = unit.rank.color.withValues(alpha: .12));
      canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF101A2D));
      canvas.drawCircle(center, radius, Paint()..color = unit.rank.color..style = PaintingStyle.stroke..strokeWidth = 2);
      drawText(canvas, unit.icon, center, unit.color, 16, true);
      drawText(canvas, 'Lv' + unit.level.toString(), Offset(center.dx, center.dy + radius + 9), const Color(0xFFD8E4F3), 8, true);
    }

    final core = Offset(size.width * .91, laneY);
    canvas.drawCircle(core, 23, Paint()..color = const Color(0xFFFF6D8A).withValues(alpha: .12));
    canvas.drawCircle(core, 12, Paint()..color = const Color(0xFF251729));
    canvas.drawCircle(core, 10, Paint()..color = const Color(0xFFFF708B)..style = PaintingStyle.stroke..strokeWidth = 2);
    drawText(canvas, '◆', core, const Color(0xFFFF93A5), 11, true);

    for (final enemy in invaders) {
      final p = enemy.progress.clamp(0.0, 1.0);
      final center = Offset(size.width * (.07 + p * .82), laneY);
      final radius = enemy.boss ? 18.0 : 11.0;
      final color = enemy.boss ? const Color(0xFFFF9B57) : const Color(0xFFFF7189);
      canvas.drawCircle(center, radius + 7, Paint()..color = color.withValues(alpha: .15));
      canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF351D2D));
      canvas.drawCircle(center, radius, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2);
      drawText(canvas, enemy.boss ? '♛' : '✹', center, color, enemy.boss ? 14 : 12, true);
      final bar = Rect.fromLTWH(center.dx - 16, center.dy - radius - 11, 32, 3);
      canvas.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(3)), Paint()..color = const Color(0xFF2B3443));
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bar.left, bar.top, bar.width * (enemy.hp / enemy.maxHp).clamp(0.0, 1.0), bar.height), const Radius.circular(3)), Paint()..color = color);
    }
    drawText(canvas, 'NIGHTFALL  /  SECTOR ' + wave.toString(), Offset(size.width * .5, size.height * .12), const Color(0xFF8096B0), 9, true);
    drawText(canvas, '✦', Offset(size.width * .18, size.height * .43), const Color(0xFF79DFFF), 10, false);
    drawText(canvas, '✦', Offset(size.width * .72, size.height * .72), const Color(0xFFC39AFF), 12, false);
  }

  void drawText(Canvas canvas, String text, Offset center, Color color, double size, bool bold) {
    final painter = TextPainter(text: TextSpan(text: text, style: TextStyle(color: color, fontSize: size, fontWeight: bold ? FontWeight.w900 : FontWeight.w500)), textDirection: TextDirection.ltr)..layout();
    painter.paint(canvas, center - Offset(painter.width / 2, painter.height / 2));
  }

  @override
  bool shouldRepaint(covariant FieldPainter old) => old.defenders != defenders || old.invaders != invaders || old.wave != wave;
}
