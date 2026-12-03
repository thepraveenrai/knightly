import 'package:dartchess/dartchess.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../chessboard/chessboard.dart';
import '../../data/settings.dart';

/// [KnightlyBoard] styled by the player's board settings (theme, pieces,
/// coordinates, legal-move dots). Use this everywhere in the app UI.
class AppBoard extends ConsumerWidget {
  const AppBoard({
    super.key,
    required this.position,
    this.orientation = Side.white,
    this.interactiveSide,
    this.selected,
    this.legalTargets = const {},
    this.lastMove,
    this.checkSquare,
    this.highlights = const {},
    this.arrows = const [],
    this.onSquareTap,
    this.onDragStart,
    this.onDrop,
    this.showCoordinates = true,
    this.animate = true,
  });

  final Position position;
  final Side orientation;
  final Side? interactiveSide;
  final Square? selected;
  final Set<Square> legalTargets;
  final BoardMove? lastMove;
  final Square? checkSquare;
  final Map<Square, Color> highlights;
  final List<BoardArrow> arrows;
  final ValueChanged<Square>? onSquareTap;
  final ValueChanged<Square>? onDragStart;
  final void Function(Square from, Square to)? onDrop;

  /// Set false for thumbnails; otherwise the player's setting applies.
  final bool showCoordinates;
  final bool animate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardSettingsProvider);
    return KnightlyBoard(
      position: position,
      orientation: orientation,
      interactiveSide: interactiveSide,
      selected: selected,
      legalTargets: s.showLegalMoves ? legalTargets : const {},
      lastMove: lastMove,
      checkSquare: checkSquare,
      highlights: highlights,
      arrows: arrows,
      onSquareTap: onSquareTap,
      onDragStart: onDragStart,
      onDrop: onDrop,
      theme: s.boardTheme,
      pieceSet: s.pieceSet,
      showCoordinates: showCoordinates && s.showCoordinates,
      animate: animate,
      haptics: s.haptics && onSquareTap != null,
      sound: s.sound && onSquareTap != null,
    );
  }
}
