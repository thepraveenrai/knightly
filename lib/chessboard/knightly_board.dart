import 'package:dartchess/dartchess.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/sound/move_sounds.dart';
import '../core/theme/board_theme.dart';
import '../core/theme/knightly_spacing.dart';
import 'board_annotations.dart';
import 'board_geometry.dart';
import 'board_painter.dart';
import 'piece_set.dart';

/// Knightly's chessboard.
///
/// A purely presentational widget: it renders a [position] plus annotations
/// and reports user intent (taps, drag start, drops) through callbacks. All
/// rules live in the controller that drives it, which lets Play, Learn,
/// Puzzles and Analysis share this one board.
class KnightlyBoard extends StatefulWidget {
  const KnightlyBoard({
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
    this.theme = BoardTheme.ivorySlate,
    this.pieceSet = const GlyphPieceSet(),
    this.showCoordinates = true,
    this.animate = true,
    this.haptics = false,
    this.sound = false,
  });

  final Position position;

  /// Side shown at the bottom.
  final Side orientation;

  /// Pieces of this side can be dragged; `null` makes the board read-only.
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

  final BoardTheme theme;
  final PieceSet pieceSet;
  final bool showCoordinates;

  /// Animate pieces when a single move is played forward.
  final bool animate;

  /// Vibrate on moves, captures and checks played forward.
  final bool haptics;

  /// Play move sounds for moves played forward.
  final bool sound;

  @override
  State<KnightlyBoard> createState() => _KnightlyBoardState();
}

class _DragState {
  _DragState(this.from, this.piece, this.position);
  final Square from;
  final Piece piece;
  Offset position;
  Square? over;
}

/// Built once; GoogleFonts styles are not free to construct per frame.
final _coordinateStyle = GoogleFonts.inter(fontWeight: FontWeight.w700);

class _KnightlyBoardState extends State<KnightlyBoard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: Motion.medium,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _anim,
    curve: Motion.curve,
  );

  /// Destination square → origin square for pieces currently animating.
  Map<Square, Square> _moving = const {};

  _DragState? _drag;
  Square? _pointerDownSquare;

  /// Set when the user drops a piece, so it doesn't also slide into place.
  bool _skipNextAnimation = false;

  @override
  void didUpdateWidget(KnightlyBoard old) {
    super.didUpdateWidget(old);
    final move = widget.lastMove;
    final steppedForward = widget.position.ply == old.position.ply + 1;
    if (widget.animate &&
        steppedForward &&
        move != null &&
        !_skipNextAnimation) {
      _moving = {move.to: move.from, ..._rookHop(move)};
      _anim.forward(from: 0);
    } else if (old.position != widget.position) {
      _moving = const {};
    }
    _skipNextAnimation = false;
    if ((widget.haptics || widget.sound) && steppedForward) {
      _feedback(old.position);
    }
  }

  /// Sound and/or vibration for a move played forward, matched to what the
  /// move did: game over, check, castling, capture or a quiet move.
  void _feedback(Position before) {
    final pos = widget.position;
    final captured = pos.board.occupied.size < before.board.occupied.size;
    final move = widget.lastMove;
    final castled =
        move != null &&
        pos.board.pieceAt(move.to)?.role == Role.king &&
        (move.to.file - move.from.file).abs() == 2;
    final over =
        pos.isCheckmate || pos.isStalemate || pos.isInsufficientMaterial;

    if (widget.sound) {
      MoveSounds.player.play(switch (()) {
        _ when over => MoveSound.gameEnd,
        _ when pos.isCheck => MoveSound.check,
        _ when castled => MoveSound.castle,
        _ when captured => MoveSound.capture,
        _ => MoveSound.move,
      });
    }
    if (widget.haptics) {
      if (pos.isCheck || over) {
        HapticFeedback.heavyImpact();
      } else if (captured) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
  }

  /// If [move] was castling, the rook's hop as destination → origin.
  Map<Square, Square> _rookHop(BoardMove move) {
    final king = widget.position.board.pieceAt(move.to);
    if (king?.role != Role.king || (move.to.file - move.from.file).abs() != 2) {
      return const {};
    }
    final rank = move.to.rank;
    final kingside = move.to.file > move.from.file;
    final rookFrom = Square.fromCoords(kingside ? File.h : File.a, rank);
    final rookTo = Square.fromCoords(kingside ? File.f : File.d, rank);
    return {rookTo: rookFrom};
  }

  @override
  void dispose() {
    _curve.dispose();
    _dragPosition.dispose();
    _anim.dispose();
    super.dispose();
  }

  bool _canDrag(Piece? piece) =>
      piece != null &&
      widget.interactiveSide != null &&
      piece.color == widget.interactiveSide &&
      widget.onDrop != null;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geo = BoardGeometry(
            size: constraints.maxWidth,
            orientation: widget.orientation,
          );
          return Semantics(
            label: 'Chessboard',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) {
                final square = geo.squareAt(d.localPosition);
                if (square != null) widget.onSquareTap?.call(square);
              },
              onPanDown: (d) =>
                  _pointerDownSquare = geo.squareAt(d.localPosition),
              onPanStart: (d) => _startDrag(geo, d.localPosition),
              onPanUpdate: (d) => _updateDrag(geo, d.localPosition),
              onPanEnd: (_) => _endDrag(),
              onPanCancel: _cancelDrag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: _buildLayers(geo),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLayers(BoardGeometry geo) {
    final board = widget.position.board;
    final s = geo.squareSize;
    final drag = _drag;

    final pieces = <Widget>[];
    for (final (square, piece) in board.pieces) {
      final isDragged = drag != null && drag.from == square;
      // Each piece is rasterised once into its own layer; moving or dragging
      // another piece never repaints it.
      Widget pieceWidget = RepaintBoundary(
        child: widget.pieceSet.build(piece, s),
      );
      if (isDragged) pieceWidget = Opacity(opacity: 0.3, child: pieceWidget);

      final p = geo.topLeft(square);
      final origin = _moving[square];
      if (origin != null) {
        // Paint-only slide from the origin: no relayout per frame.
        final delta = geo.topLeft(origin) - p;
        pieceWidget = AnimatedBuilder(
          animation: _curve,
          builder: (context, child) => Transform.translate(
            offset: delta * (1 - _curve.value),
            child: child,
          ),
          child: pieceWidget,
        );
      }
      pieces.add(
        Positioned(
          key: ValueKey(('piece', square)),
          left: p.dx,
          top: p.dy,
          child: pieceWidget,
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: BoardBackgroundPainter(
                geometry: geo,
                theme: widget.theme,
                showCoordinates: widget.showCoordinates,
                coordinateStyle: _coordinateStyle,
                lastMove: widget.lastMove,
                selected: widget.selected,
                checkSquare: widget.checkSquare,
                dragTarget: drag?.over,
                legalTargets: widget.legalTargets,
                occupied: board.occupied.squares.toSet(),
                highlights: widget.highlights,
              ),
            ),
          ),
        ),
        ...pieces,
        if (widget.arrows.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: BoardArrowPainter(
                  geometry: geo,
                  arrows: widget.arrows,
                  defaultColor: widget.theme.arrow,
                ),
              ),
            ),
          ),
        if (drag != null)
          Positioned.fill(
            child: IgnorePointer(
              // Only this layer follows the finger; the board itself is not
              // rebuilt on every pointer move.
              child: ValueListenableBuilder<Offset>(
                valueListenable: _dragPosition,
                builder: (context, pos, child) => Transform.translate(
                  // Lift the piece above the finger so it stays visible.
                  offset: Offset(pos.dx - s * 0.65, pos.dy - s * 1.15),
                  child: child,
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: RepaintBoundary(
                    child: SizedBox.square(
                      dimension: s * 1.3,
                      child: widget.pieceSet.build(drag.piece, s * 1.3),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  final _dragPosition = ValueNotifier(Offset.zero);

  void _startDrag(BoardGeometry geo, Offset local) {
    final from = _pointerDownSquare ?? geo.squareAt(local);
    if (from == null) return;
    final piece = widget.position.board.pieceAt(from);
    if (!_canDrag(piece)) return;
    widget.onDragStart?.call(from);
    _dragPosition.value = local;
    setState(() {
      _moving = const {};
      _drag = _DragState(from, piece!, local)..over = geo.squareAt(local);
    });
  }

  void _updateDrag(BoardGeometry geo, Offset local) {
    final drag = _drag;
    if (drag == null) return;
    drag.position = local;
    _dragPosition.value = local;
    // Rebuild the board only when the hovered square changes.
    final over = geo.squareAt(local);
    if (over != drag.over) setState(() => drag.over = over);
  }

  void _endDrag() {
    final drag = _drag;
    if (drag == null) return;
    setState(() => _drag = null);
    final to = drag.over;
    if (to != null && to != drag.from) {
      _skipNextAnimation = true;
      widget.onDrop?.call(drag.from, to);
      // If the move was rejected the position won't change; clear the flag on
      // the next frame so a later move still animates.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _skipNextAnimation = false;
      });
    }
  }

  void _cancelDrag() {
    if (_drag != null) setState(() => _drag = null);
  }
}
