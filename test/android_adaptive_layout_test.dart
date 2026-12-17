import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucky_defence/main.dart';

void main() {
  const boardKey = ValueKey('test-board');

  Future<void> pumpViewport(
    WidgetTester tester,
    GameData game,
    Size size,
    EdgeInsets insets,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size, padding: insets, viewPadding: insets),
        child: Portrait(game, (_, _) => const SizedBox.expand(key: boardKey),
            loading: true),
      ),
    ));
    await tester.pump();
  }

  testWidgets('landscape preserves a centered portrait board and cutout margins',
      (tester) async {
    // 목적/방법: 양쪽 화면 인셋이 있는 가로 화면에서 게임판을 가운데 배치하는지 확인.
    final game = GameData();
    addTearDown(game.dispose);
    await pumpViewport(tester, game, const Size(900, 400),
        const EdgeInsets.fromLTRB(45, 14, 25, 22));
    final board = tester.getRect(find.byKey(boardKey));
    expect(board.width, lessThan(board.height));
    expect(board.center.dx, closeTo((45 + 900 - 25) / 2, 1));
    expect(board.left, greaterThanOrEqualTo(45));
    expect(board.right, lessThanOrEqualTo(875));
    expect(tester.takeException(), isNull);
  });

  testWidgets('short split-screen keeps the board scrollable and footer inset',
      (tester) async {
    // 목적/방법: 높이가 작은 분할 화면에서 보드를 스크롤하고 하단 시스템 영역을 피하는지 확인.
    final game = GameData();
    addTearDown(game.dispose);
    await pumpViewport(tester, game, const Size(380, 300),
        const EdgeInsets.fromLTRB(0, 20, 0, 24));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    expect(tester.getRect(find.byType(SingleChildScrollView)).bottom,
        lessThanOrEqualTo(300 - 24 - 54));
    expect(tester.takeException(), isNull);
  });
}
