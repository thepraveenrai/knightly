import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:knightly/app/app.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/chessboard/chessboard.dart';
import 'package:knightly/features/game/game_controller.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    // Tests run offline; fall back to the default font instead of fetching.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ProviderScope(child: KnightlyApp()));
    await tester.pumpAndSettle();
  }

  testWidgets('boots to Home with five tabs', (tester) async {
    await pumpApp(tester);
    expect(find.text('Pass & Play'), findsOneWidget);
    for (final label in ['Home', 'Play', 'Learn', 'Puzzles', 'Profile']) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('each tab renders', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Learn').last);
    await tester.pumpAndSettle();
    expect(find.text('Interactive lessons'), findsOneWidget);

    await tester.tap(find.text('Puzzles').last);
    await tester.pumpAndSettle();
    expect(find.text('Themes'), findsOneWidget);

    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    expect(find.text('Achievements'), findsOneWidget);

    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    expect(find.text('Meet the bots'), findsOneWidget);
  });

  testWidgets('play a move on the board by tapping', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();

    final board = find.byKey(const ValueKey('local-board'));
    expect(board, findsOneWidget);
    final rect = tester.getRect(board);
    final s = rect.width / 8;
    Offset center(String name) {
      final sq = Square.fromName(name);
      return rect.topLeft +
          Offset((sq.file + 0.5) * s, (7 - sq.rank + 0.5) * s);
    }

    await tester.tapAt(center('e2'));
    await tester.pump();
    await tester.tapAt(center('e4'));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(tester.element(board));
    expect(container.read(localGameProvider).game.lastMove?.san, 'e4');
    expect(find.text('e4'), findsOneWidget, reason: 'shown in move list');
  });

  testWidgets('drag and drop a knight', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();

    final board = find.byKey(const ValueKey('local-board'));
    final rect = tester.getRect(board);
    final s = rect.width / 8;
    final from = rect.topLeft + Offset(6.5 * s, 7.5 * s); // g1
    final to = rect.topLeft + Offset(5.5 * s, 5.5 * s); // f3

    await tester.dragFrom(from, to - from);
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(tester.element(board));
    expect(container.read(localGameProvider).game.lastMove?.san, 'Nf3');
  });

  testWidgets('board renders a read-only position', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 320,
            child: KnightlyBoard(position: ChessGame.standard().position),
          ),
        ),
      ),
    );
    expect(find.byType(KnightlyBoard), findsOneWidget);
  });
}
