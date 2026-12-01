import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:knightly/chessboard/piece_colors.dart';
import 'package:knightly/chessboard/piece_set.dart';
import 'package:knightly/core/theme/board_theme.dart';
import 'package:knightly/data/settings.dart';

void main() {
  test('defaults, changes persist to the store and reload', () {
    final store = MemorySettingsStore();
    var c = ProviderContainer(
      overrides: [settingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);

    var s = c.read(boardSettingsProvider);
    expect(s.boardTheme.id, BoardTheme.ivorySlate.id);
    expect(s.pieceSet.id, PieceSets.knightly.id);
    expect(s.showCoordinates, isTrue);
    expect(s.showLegalMoves, isTrue);

    c.read(boardSettingsProvider.notifier)
      ..setBoardTheme(BoardTheme.midnight)
      ..setPieceSet(PieceSets.fantasy)
      ..setShowCoordinates(false)
      ..setShowLegalMoves(false);

    // A fresh container (app restart) reads the saved values.
    c = ProviderContainer(
      overrides: [settingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    s = c.read(boardSettingsProvider);
    expect(s.boardTheme.id, 'midnight');
    expect(s.pieceSet.id, 'fantasy');
    expect(s.showCoordinates, isFalse);
    expect(s.showLegalMoves, isFalse);
  });

  test('piece colours persist and apply only to recolourable sets', () {
    final store = MemorySettingsStore();
    var c = ProviderContainer(
      overrides: [settingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    c.read(boardSettingsProvider.notifier).setPieceColors(PieceColors.royal);

    c = ProviderContainer(
      overrides: [settingsStoreProvider.overrideWithValue(store)],
    );
    addTearDown(c.dispose);
    var s = c.read(boardSettingsProvider);
    expect(s.pieceColors, PieceColors.royal);
    expect(s.pieceSet.id, 'knightly');
    expect(
      (s.pieceSet as SvgPieceSet).colors,
      PieceColors.royal,
      reason: 'Knightly is recoloured',
    );
    // Same instance every time: stable identity avoids repaints.
    expect(
      identical(s.pieceSet, c.read(boardSettingsProvider).pieceSet),
      isTrue,
    );

    c.read(boardSettingsProvider.notifier).setPieceSet(PieceSets.fantasy);
    s = c.read(boardSettingsProvider);
    expect(
      identical(s.pieceSet, PieceSets.fantasy),
      isTrue,
      reason: 'lichess artwork keeps its own colours',
    );

    c.read(boardSettingsProvider.notifier).setPieceSet(PieceSets.classic);
    final classic = c.read(boardSettingsProvider).pieceSet as GlyphPieceSet;
    expect(classic.blackFill, PieceColors.royal.blackFill);
  });

  test('catalogues have unique ids and safe fallbacks', () {
    expect(
      BoardTheme.all.map((t) => t.id).toSet(),
      hasLength(BoardTheme.all.length),
    );
    expect(
      PieceSets.all.map((p) => p.id).toSet(),
      hasLength(PieceSets.all.length),
    );
    expect(BoardTheme.all.length, greaterThanOrEqualTo(4));
    expect(PieceSets.all.length, greaterThanOrEqualTo(4));
    expect(BoardTheme.byId('gone'), BoardTheme.ivorySlate);
    expect(PieceSets.byId(null), PieceSets.knightly);
  });
}
