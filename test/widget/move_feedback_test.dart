import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:knightly/app/app.dart';
import 'package:knightly/chess/chess.dart';
import 'package:knightly/core/sound/move_sounds.dart';
import 'package:knightly/data/settings.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';

class RecordingSoundPlayer implements SoundPlayer {
  final played = <MoveSound>[];
  @override
  void play(MoveSound sound) => played.add(sound);
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  late RecordingSoundPlayer sounds;

  setUp(() {
    sounds = RecordingSoundPlayer();
    MoveSounds.player = sounds;
  });
  tearDown(() => MoveSounds.player = const SilentSoundPlayer());

  Future<void> playLine(
    WidgetTester tester,
    List<(String, String)> moves, {
    MemorySettingsStore? store,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...testOverrides(engine: FakeEngine()),
          settingsStoreProvider.overrideWithValue(
            store ?? MemorySettingsStore(),
          ),
        ],
        child: const KnightlyApp(),
      ),
    );
    await tester.runAsync(GoogleFonts.pendingFonts);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-pass-and-play')));
    await tester.pumpAndSettle();

    Offset at(String name) {
      final r = tester.getRect(find.byKey(const ValueKey('game-board')));
      final s = r.width / 8;
      final sq = Square.fromName(name);
      return r.topLeft + Offset((sq.file + .5) * s, (7 - sq.rank + .5) * s);
    }

    for (final (f, t) in moves) {
      await tester.tapAt(at(f));
      await tester.pump();
      await tester.tapAt(at(t));
      await tester.pumpAndSettle();
    }
  }

  testWidgets('each kind of move has its own sound', (tester) async {
    await playLine(tester, [
      ('e2', 'e4'), // move
      ('d7', 'd5'), // move
      ('e4', 'd5'), // capture
      ('d8', 'd5'), // capture
      ('g1', 'f3'), // move
      ('d5', 'e5'), // check
    ]);
    expect(sounds.played, [
      MoveSound.move,
      MoveSound.move,
      MoveSound.capture,
      MoveSound.capture,
      MoveSound.move,
      MoveSound.check,
    ]);
  });

  testWidgets('checkmate plays the game-over sound', (tester) async {
    await playLine(tester, [
      ('f2', 'f3'),
      ('e7', 'e5'),
      ('g2', 'g4'),
      ('d8', 'h4'),
    ]);
    expect(sounds.played.last, MoveSound.gameEnd);
  });

  testWidgets('turning sound effects off silences moves', (tester) async {
    final store = MemorySettingsStore();
    await store.setBool('board.sound', false);
    await playLine(tester, [('e2', 'e4')], store: store);
    expect(sounds.played, isEmpty);
  });
}
