import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess.dart';

/// A move waiting for the player to choose a promotion piece.
typedef PendingPromotion = ({Square from, Square to});

/// Everything the game screen needs to render.
final class GameViewState {
  const GameViewState({
    required this.game,
    this.selected,
    this.pendingPromotion,
    this.orientation = Side.white,
    this.autoRotate = false,
  });

  final ChessGame game;
  final Square? selected;
  final PendingPromotion? pendingPromotion;

  /// Side shown at the bottom of the board.
  final Side orientation;

  /// Pass & Play: rotate the board to face whoever is to move.
  final bool autoRotate;

  Set<Square> get legalTargets =>
      selected == null ? const {} : game.legalDestinationsFrom(selected!);

  GameViewState copyWith({
    ChessGame? game,
    Square? Function()? selected,
    PendingPromotion? Function()? pendingPromotion,
    Side? orientation,
    bool? autoRotate,
  }) => GameViewState(
    game: game ?? this.game,
    selected: selected != null ? selected() : this.selected,
    pendingPromotion: pendingPromotion != null
        ? pendingPromotion()
        : this.pendingPromotion,
    orientation: orientation ?? this.orientation,
    autoRotate: autoRotate ?? this.autoRotate,
  );
}

/// Drives a local (same-device) game. The AI controller in Phase 2 will build
/// on the same state and intents, adding engine replies.
class GameController extends Notifier<GameViewState> {
  @override
  GameViewState build() => GameViewState(game: ChessGame.standard());

  ChessGame get game => state.game;

  /// Tap-to-move: select a piece, then tap a destination.
  void tapSquare(Square square) {
    if (game.status.isOver || state.pendingPromotion != null) return;
    final selected = state.selected;

    if (selected != null && game.isLegal(selected, square)) {
      _attemptMove(selected, square);
      return;
    }

    final piece = game.pieceAt(square);
    final isOwnPiece = piece != null && piece.color == game.turn;
    if (isOwnPiece && square != selected) {
      state = state.copyWith(selected: () => square);
    } else {
      state = state.copyWith(selected: () => null);
    }
  }

  /// Called when the player starts dragging a piece.
  void select(Square square) {
    if (game.status.isOver) return;
    final piece = game.pieceAt(square);
    if (piece == null || piece.color != game.turn) return;
    state = state.copyWith(selected: () => square);
  }

  /// Drag-and-drop move.
  void dropPiece(Square from, Square to) {
    if (game.status.isOver) return;
    if (game.isLegal(from, to)) {
      _attemptMove(from, to);
    } else {
      state = state.copyWith(selected: () => null);
    }
  }

  void _attemptMove(Square from, Square to) {
    if (game.isPromotion(from, to)) {
      state = state.copyWith(
        selected: () => null,
        pendingPromotion: () => (from: from, to: to),
      );
      return;
    }
    _commit(game.play(from, to));
  }

  void completePromotion(Role role) {
    final pending = state.pendingPromotion;
    if (pending == null) return;
    _commit(game.play(pending.from, pending.to, promotion: role));
  }

  void cancelPromotion() {
    state = state.copyWith(pendingPromotion: () => null);
  }

  void _commit(ChessGame? next) {
    if (next == null) return;
    state = state.copyWith(
      game: next,
      selected: () => null,
      pendingPromotion: () => null,
      orientation: state.autoRotate ? next.turn : null,
    );
  }

  void undo() {
    if (!game.canUndo && game.resignedBy == null) return;
    final previous = game.undo();
    state = state.copyWith(
      game: previous,
      selected: () => null,
      pendingPromotion: () => null,
      orientation: state.autoRotate ? previous.turn : null,
    );
  }

  void resign() {
    state = state.copyWith(
      game: game.resign(game.turn),
      selected: () => null,
      pendingPromotion: () => null,
    );
  }

  void restart() {
    state = GameViewState(
      game: ChessGame.standard(),
      autoRotate: state.autoRotate,
    );
  }

  void flipBoard() {
    state = state.copyWith(orientation: state.orientation.opposite);
  }

  void setAutoRotate(bool value) {
    state = state.copyWith(
      autoRotate: value,
      orientation: value ? game.turn : null,
    );
  }
}

final localGameProvider =
    NotifierProvider.autoDispose<GameController, GameViewState>(
      GameController.new,
    );
