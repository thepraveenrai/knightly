import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:knightly/app/app.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/chessboard/chessboard.dart';
import 'package:knightly/data/game_repository.dart';
import 'package:knightly/data/settings.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';

void main() {
  setUpAll(() {
    // Tests run offline; fall back to the default font instead of fetching.
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  late FakeEngine engine;

  Future<void> pumpApp(
    WidgetTester tester, {
    GameRepository? repository,
  }) async {
    engine = FakeEngine();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: testOverrides(engine: engine, repository: repository),
        child: const KnightlyApp(),
      ),
    );
    // Bundled fonts load asynchronously; let them finish inside the test.
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
  }

  Offset squareCenter(
    WidgetTester tester,
    String name, {
    Side bottom = Side.white,
  }) {
    final rect = tester.getRect(find.byKey(const ValueKey('game-board')));
    final s = rect.width / 8;
    final sq = Square.fromName(name);
    final col = bottom == Side.white ? sq.file : 7 - sq.file;
    final row = bottom == Side.white ? 7 - sq.rank : sq.rank;
    return rect.topLeft + Offset((col + 0.5) * s, (row + 0.5) * s);
  }

  Future<void> openPassAndPlay(WidgetTester tester) async {
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-pass-and-play')));
    await tester.pumpAndSettle();
  }

  testWidgets('boots to Home with five tabs', (tester) async {
    await pumpApp(tester);
    expect(find.text('Ready for a game?'), findsOneWidget);
    for (final label in ['Home', 'Play', 'Learn', 'Puzzles', 'Profile']) {
      expect(find.text(label), findsWidgets);
    }
  });

  testWidgets('each tab renders', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Learn').last);
    await tester.pumpAndSettle();
    expect(find.text('UP NEXT'), findsOneWidget);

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

  testWidgets('Pass & Play: tap to move', (tester) async {
    await pumpApp(tester);
    await openPassAndPlay(tester);

    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e4'));
    await tester.pumpAndSettle();

    expect(find.text('e4'), findsOneWidget, reason: 'shown in move list');
  });

  testWidgets('Pass & Play: drag and drop a knight', (tester) async {
    await pumpApp(tester);
    await openPassAndPlay(tester);

    final from = squareCenter(tester, 'g1');
    final to = squareCenter(tester, 'f3');
    await tester.dragFrom(from, to - from);
    await tester.pumpAndSettle();

    expect(find.text('Nf3'), findsOneWidget);
  });

  testWidgets('vs Computer: choose a bot, move, bot replies, game is saved', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-computer-setup')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('The Duchess'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-computer-game')));
    await tester.pumpAndSettle();
    expect(find.text('vs The Duchess'), findsOneWidget);

    engine.scripted.add('e7e5');
    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e4'));
    await tester.pumpAndSettle();

    expect(find.text('e4'), findsOneWidget);
    expect(find.text('e5'), findsOneWidget, reason: 'bot replied');

    // Hint draws an explanation card.
    engine.scripted.add('g1f3');
    await tester.tap(find.text('Hint'));
    await tester.pumpAndSettle();
    expect(find.text('Try Nf3'), findsOneWidget);

    // Leaving keeps the game available to continue from Home.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('continue-game')), findsOneWidget);
  });

  testWidgets('Settings: change board and piece style', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Profile').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Ivory & Slate · Knightly pieces'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('board-emerald')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pieces-chessnut')));
    await tester.tap(find.byKey(const ValueKey('pieces-chessnut')));
    await tester.pumpAndSettle();
    final s = ProviderScope.containerOf(
      tester.element(find.byKey(const ValueKey('pieces-chessnut'))),
    ).read(boardSettingsProvider);
    expect(s.boardTheme.id, 'emerald');
    expect(s.pieceSet.id, 'chessnut');

    // The preview board at the top reflects the choice.
    await tester.scrollUntilVisible(
      find.text('Emerald · Chessnut pieces'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    final board = tester.widget<KnightlyBoard>(
      find.descendant(
        of: find.byKey(const ValueKey('settings-preview')),
        matching: find.byType(KnightlyBoard),
      ),
    );
    expect(board.theme.id, 'emerald');
    expect(board.pieceSet.id, 'chessnut');
  });

  testWidgets('large system text: every tab lays out without overflow', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester);
    for (final tab in ['Play', 'Learn', 'Puzzles', 'Profile', 'Home']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-computer-setup')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-computer-game')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Learn: complete the Rook lesson and earn stars', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Learn').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lesson-row-pieces-rook')));
    await tester.pumpAndSettle();

    Offset at(String name) {
      final rect = tester.getRect(find.byKey(const ValueKey('lesson-board')));
      final s = rect.width / 8;
      final sq = Square.fromName(name);
      return rect.topLeft + Offset((sq.file + .5) * s, (7 - sq.rank + .5) * s);
    }

    Future<void> next() async {
      await tester.tap(find.byKey(const ValueKey('lesson-continue')));
      await tester.pumpAndSettle();
    }

    await next(); // explanation
    for (final sq in ['d5', 'd6', 'd7', 'd8', 'c4']) {
      await tester.tapAt(at(sq));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    await next(); // quiz solved
    await tester.tapAt(at('d4'));
    await tester.pump();
    await tester.tapAt(at('d6'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Rooks capture'), findsOneWidget);
    await next(); // capture solved
    await next(); // last explanation → Finish
    expect(find.text('Lesson complete'.toUpperCase()), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lesson-done')));
    await tester.pumpAndSettle();
    expect(find.text('1 of 30 lessons'), findsOneWidget);
  });

  testWidgets('Puzzles: solve a mate-in-1 and the rating goes up', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Puzzles').last);
    await tester.pumpAndSettle();
    expect(find.text('800'), findsOneWidget, reason: 'starting rating');

    final tile = find.byKey(const ValueKey('theme-mateIn1'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();

    // Closest unseen mate-in-1 to 800 is the knight-guarded queen mate.
    Offset at(String name) {
      final rect = tester.getRect(find.byKey(const ValueKey('puzzle-board')));
      final s = rect.width / 8;
      final sq = Square.fromName(name);
      return rect.topLeft + Offset((sq.file + .5) * s, (7 - sq.rank + .5) * s);
    }

    await tester.tapAt(at('h5'));
    await tester.pump();
    await tester.tapAt(at('h7'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Solved!'), findsOneWidget);
    expect(find.textContaining('rating +16'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.text('816'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
  });

  testWidgets('Review: finish a game and open the analysis', (tester) async {
    await pumpApp(tester);
    await openPassAndPlay(tester);
    for (final (f, t) in [
      ('f2', 'f3'),
      ('e7', 'e5'),
      ('g2', 'g4'),
      ('d8', 'h4'),
    ]) {
      await tester.tapAt(squareCenter(tester, f));
      await tester.pump();
      await tester.tapAt(squareCenter(tester, t));
      await tester.pumpAndSettle();
    }
    expect(find.text('Black wins'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('review-game')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('review-summary')), findsOneWidget);
    expect(find.text('accuracy'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('eval-graph')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('nav-last')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('move-card')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Checkmate'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('nav-first')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Starting position'), findsOneWidget);
  });

  testWidgets('Meet the bots opens the picker with that bot selected', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    final card = find.byKey(const ValueKey('meet-rookie'));
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('Play Rook-ie'), findsOneWidget);
  });

  testWidgets('every bot card shows its full rating', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    final row = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('meet-pip')));
    await tester.pumpAndSettle();
    for (final bot in [...Bots.all, Bots.custom(1500)]) {
      final rating = find.byKey(ValueKey('meet-rating-${bot.id}'));
      await tester.scrollUntilVisible(rating, 200, scrollable: row);
      expect(find.text('${bot.rating}'), findsWidgets);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(of: rating, matching: find.byType(RichText)),
      );
      expect(
        paragraph.didExceedMaxLines,
        isFalse,
        reason: '${bot.name} rating is cut off',
      );
    }
  });

  testWidgets('custom bot: pick a rating and play it', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    final pip = find.byKey(const ValueKey('meet-pip'));
    await tester.ensureVisible(pip);
    await tester.pumpAndSettle();
    // Knightly Engine is last in the horizontal row of bots.
    final card = find.byKey(const ValueKey('meet-custom-1500'));
    final row = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
    );
    await tester.scrollUntilVisible(card, 300, scrollable: row);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('custom-rating')), findsOneWidget);
    expect(find.text('Play Knightly Engine (1500)'), findsOneWidget);

    final up = find.byKey(const ValueKey('custom-rating-up'));
    await tester.ensureVisible(up);
    await tester.tap(up);
    await tester.pumpAndSettle();
    await tester.tap(up);
    await tester.pumpAndSettle();
    expect(find.text('Play Knightly Engine (1600)'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('start-computer-game')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Knightly Engine'), findsWidgets);
  });

  testWidgets('a move gives haptic feedback', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          calls.add(call.arguments as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpApp(tester);
    await openPassAndPlay(tester);
    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e4'));
    await tester.pumpAndSettle();
    expect(calls, contains('HapticFeedbackType.selectionClick'));
  });

  testWidgets('Abort game discards it and leaves the game screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await openPassAndPlay(tester);
    await tester.tapAt(squareCenter(tester, 'e2'));
    await tester.pump();
    await tester.tapAt(squareCenter(tester, 'e4'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('abort-game')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abort'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('game-board')), findsNothing);
    expect(find.text('Meet the bots'), findsOneWidget, reason: 'back on Play');
    expect(
      find.byKey(const ValueKey('continue-game')),
      findsNothing,
      reason: 'aborted game is not offered to continue',
    );
  });

  testWidgets('Go Home from the game-over sheet', (tester) async {
    // Saved games load with phone-like latency, to catch a stale
    // "Continue game" card flashing on Home.
    await pumpApp(tester, repository: SlowGameRepository.inMemory());
    await openPassAndPlay(tester);
    for (final (f, t) in [
      ('f2', 'f3'),
      ('e7', 'e5'),
      ('g2', 'g4'),
      ('d8', 'h4'),
    ]) {
      await tester.tapAt(squareCenter(tester, f));
      await tester.pump();
      await tester.tapAt(squareCenter(tester, t));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(const ValueKey('go-home')));
    // Frame by frame: the finished game must never flash up as "Continue".
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byKey(const ValueKey('continue-game')), findsNothing);
    }
    await tester.pumpAndSettle();
    expect(find.text('Ready for a game?'), findsOneWidget);
    expect(find.byKey(const ValueKey('continue-game')), findsNothing);
    // Let the closed game finish its last save.
    await tester.pump(const Duration(milliseconds: 50));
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
