import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../chess/chess.dart';
import '../../data/providers.dart';
import '../../data/saved_game.dart';

/// What kind of game to start (or which saved game to resume).
final class GameSetup {
  const GameSetup.local({this.resume})
    : mode = GameMode.local,
      botId = null,
      playerSide = null;

  const GameSetup.computer({
    required String this.botId,
    required Side this.playerSide,
    this.resume,
  }) : mode = GameMode.computer;

  factory GameSetup.resume(SavedGame game) => game.mode == GameMode.computer
      ? GameSetup.computer(
          botId: game.botId ?? Bots.all.first.id,
          playerSide: game.playerSide ?? Side.white,
          resume: game,
        )
      : GameSetup.local(resume: game);

  final GameMode mode;
  final String? botId;
  final Side? playerSide;
  final SavedGame? resume;

  bool get isComputer => mode == GameMode.computer;
  BotProfile? get bot => botId == null ? null : Bots.byId(botId!);

  @override
  bool operator ==(Object other) =>
      other is GameSetup &&
      other.mode == mode &&
      other.botId == botId &&
      other.playerSide == playerSide &&
      other.resume?.id == resume?.id;

  @override
  int get hashCode => Object.hash(mode, botId, playerSide, resume?.id);
}

/// A move waiting for the player to choose a promotion piece.
typedef PendingPromotion = ({Square from, Square to});

/// A suggested move with a plain-language explanation.
final class Hint {
  const Hint({
    required this.from,
    required this.to,
    required this.san,
    required this.explanation,
    this.evaluation,
  });

  final Square from;
  final Square to;
  final String san;
  final String explanation;
  final Eval? evaluation;
}

/// Everything the game screen needs to render.
final class GameViewState {
  const GameViewState({
    required this.game,
    this.selected,
    this.pendingPromotion,
    this.orientation = Side.white,
    this.autoRotate = false,
    this.isThinking = false,
    this.hint,
    this.hintLoading = false,
    this.engineError,
  });

  final ChessGame game;
  final Square? selected;
  final PendingPromotion? pendingPromotion;

  /// Side shown at the bottom of the board.
  final Side orientation;

  /// Pass & Play: rotate the board to face whoever is to move.
  final bool autoRotate;

  /// The bot is choosing a move.
  final bool isThinking;

  final Hint? hint;
  final bool hintLoading;

  /// Set when the engine could not be reached.
  final String? engineError;

  Set<Square> get legalTargets =>
      selected == null ? const {} : game.legalDestinationsFrom(selected!);

  GameViewState copyWith({
    ChessGame? game,
    Square? Function()? selected,
    PendingPromotion? Function()? pendingPromotion,
    Side? orientation,
    bool? autoRotate,
    bool? isThinking,
    Hint? Function()? hint,
    bool? hintLoading,
    String? Function()? engineError,
  }) => GameViewState(
    game: game ?? this.game,
    selected: selected != null ? selected() : this.selected,
    pendingPromotion: pendingPromotion != null
        ? pendingPromotion()
        : this.pendingPromotion,
    orientation: orientation ?? this.orientation,
    autoRotate: autoRotate ?? this.autoRotate,
    isThinking: isThinking ?? this.isThinking,
    hint: hint != null ? hint() : this.hint,
    hintLoading: hintLoading ?? this.hintLoading,
    engineError: engineError != null ? engineError() : this.engineError,
  );
}

/// Minimum time a bot appears to "think", so instant replies don't feel
/// robotic. Overridden to zero in tests.
final botPacingProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 250),
);

/// Drives a game: Pass & Play, or human vs. bot.
class GameController extends Notifier<GameViewState> {
  GameController(this.setup);

  final GameSetup setup;

  late String _id;

  /// Id of the saved game (for review).
  String get gameId => _id;
  late DateTime _createdAt;
  final _selector = MoveSelector();
  final _random = math.Random();

  /// Bumped to invalidate in-flight engine work (undo, restart, dispose).
  int _generation = 0;

  late ChessEngine _engine;

  /// Number of engine searches this controller has in flight.
  int _searches = 0;

  ChessGame get game => state.game;
  BotProfile? get bot => setup.bot;

  /// Runs an engine search, tracking it so it can be stopped on dispose.
  Future<EngineResult> _search(EngineRequest request) async {
    _searches++;
    try {
      return await _engine.search(request);
    } finally {
      _searches--;
    }
  }

  @override
  GameViewState build() {
    final engine = _engine = ref.read(chessEngineProvider);
    final repo = ref.read(gameRepositoryProvider);
    ref.onDispose(() {
      _generation++;
      if (_searches > 0) engine.stop();
      // Quiet per-move saves are done; refresh Continue / history once.
      if (_announced) repo.notifyChanged();
    });

    final resume = setup.resume;
    _id = resume?.id ?? _newId();
    _createdAt = resume?.createdAt ?? DateTime.now();
    final game = resume?.toGame() ?? ChessGame.standard();

    if (setup.isComputer) {
      if (resume == null) unawaited(_engine.newGame().catchError((_) {}));
      scheduleMicrotask(_maybeBotMove);
    }

    return GameViewState(
      game: game,
      orientation: setup.playerSide ?? Side.white,
    );
  }

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 20)}';

  bool get isPlayersTurn => !setup.isComputer || game.turn == setup.playerSide;

  bool get canPlayerMove =>
      game.status.isOngoing &&
      isPlayersTurn &&
      !state.isThinking &&
      state.pendingPromotion == null;

  /// Takebacks against the bot only rewind the player's own moves.
  bool get canUndo {
    if (game.resignedBy != null) return true;
    if (!setup.isComputer) return game.canUndo;
    return game.moves.any((m) => m.side == setup.playerSide);
  }

  // ---------------------------------------------------------------------------
  // Player input
  // ---------------------------------------------------------------------------

  void tapSquare(Square square) {
    if (!canPlayerMove) return;
    final selected = state.selected;

    if (selected != null && game.isLegal(selected, square)) {
      _attemptMove(selected, square);
      return;
    }

    final piece = game.pieceAt(square);
    final isOwnPiece = piece != null && piece.color == game.turn;
    state = state.copyWith(
      selected: () => isOwnPiece && square != selected ? square : null,
    );
  }

  void select(Square square) {
    if (!canPlayerMove) return;
    final piece = game.pieceAt(square);
    if (piece == null || piece.color != game.turn) return;
    state = state.copyWith(selected: () => square);
  }

  void dropPiece(Square from, Square to) {
    if (!canPlayerMove) return;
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
    state = state.copyWith(pendingPromotion: () => null);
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
      hint: () => null,
      isThinking: false,
      orientation: !setup.isComputer && state.autoRotate ? next.turn : null,
    );
    _persist();
    _maybeBotMove();
  }

  // ---------------------------------------------------------------------------
  // Bot
  // ---------------------------------------------------------------------------

  void _maybeBotMove() {
    if (!ref.mounted || !setup.isComputer) return;
    if (game.status.isOver || isPlayersTurn || state.isThinking) return;
    unawaited(_botMove());
  }

  Future<void> _botMove() async {
    final generation = _generation;
    final position = game;
    final profile = bot!;
    state = state.copyWith(isThinking: true, engineError: () => null);
    final started = DateTime.now();

    try {
      final result = await _search(
        profile.request(
          startFen: position.startFen,
          uciMoves: position.uciMoves,
        ),
      );
      final uci = _selector.choose(
        style: profile.style,
        result: result,
        sideToMove: position.turn,
        legalUciMoves: position.legalUciMoves,
      );

      final pacing = ref.read(botPacingProvider);
      if (pacing > Duration.zero) {
        final jitter = Duration(milliseconds: _random.nextInt(250));
        final wait = pacing + jitter - DateTime.now().difference(started);
        if (wait > Duration.zero) await Future<void>.delayed(wait);
      }

      if (!ref.mounted || generation != _generation) return;
      // Never leave the bot stuck on its turn: if the chosen move can't be
      // played, fall back to the engine's best move, then any legal move.
      final legal = position.legalUciMoves;
      final next = [
        uci,
        result.bestMove,
        ...legal,
      ].nonNulls.map(position.playUci).nonNulls.firstOrNull;
      if (next == null) {
        state = state.copyWith(isThinking: false);
        return;
      }
      _commit(next);
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(
        isThinking: false,
        engineError: () =>
            'The chess engine is not available on this device right now.',
      );
    }
  }

  /// Retries the bot's move after an engine error.
  void retryBot() {
    state = state.copyWith(engineError: () => null);
    _maybeBotMove();
  }

  // ---------------------------------------------------------------------------
  // Hints
  // ---------------------------------------------------------------------------

  Future<void> requestHint() async {
    if (!canPlayerMove || state.hintLoading) return;
    if (state.hint != null) {
      state = state.copyWith(hint: () => null);
      return;
    }
    final generation = _generation;
    final position = game;
    state = state.copyWith(hintLoading: true, engineError: () => null);
    try {
      final result = await _search(
        EngineRequest(
          startFen: position.startFen,
          uciMoves: position.uciMoves,
          limit: const MoveTimeLimit(Duration(milliseconds: 600)),
        ),
      );
      if (!ref.mounted || generation != _generation) return;
      final best = result.bestMove;
      final played = best == null ? null : position.playUci(best);
      final move = played?.lastMove;
      if (move == null) {
        state = state.copyWith(hintLoading: false);
        return;
      }
      state = state.copyWith(
        hintLoading: false,
        hint: () => Hint(
          from: move.from,
          to: move.to,
          san: move.san,
          evaluation: result.evaluation,
          explanation: MoveExplainer.explain(
            game: position,
            move: move,
            evaluation: result.evaluation,
          ),
        ),
      );
    } on Object {
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(
        hintLoading: false,
        engineError: () =>
            'Hints need the on-device engine, which is '
            'not available right now.',
      );
    }
  }

  void dismissHint() => state = state.copyWith(hint: () => null);

  // ---------------------------------------------------------------------------
  // Game controls
  // ---------------------------------------------------------------------------

  void _cancelEngineWork() {
    _generation++;
    if (_searches > 0) _engine.stop();
  }

  void undo() {
    if (!canUndo) return;
    _cancelEngineWork();
    var previous = game.undo();
    if (setup.isComputer && game.resignedBy == null) {
      // Rewind to the player's turn.
      while (previous.turn != setup.playerSide && previous.canUndo) {
        previous = previous.undo();
      }
    }
    state = state.copyWith(
      game: previous,
      selected: () => null,
      pendingPromotion: () => null,
      hint: () => null,
      isThinking: false,
      hintLoading: false,
      orientation: !setup.isComputer && state.autoRotate ? previous.turn : null,
    );
    _persist();
    _maybeBotMove();
  }

  void resign() {
    if (game.status.isOver) return;
    _cancelEngineWork();
    state = state.copyWith(
      game: game.resign(setup.playerSide ?? game.turn),
      selected: () => null,
      pendingPromotion: () => null,
      hint: () => null,
      isThinking: false,
      hintLoading: false,
    );
    _persist();
  }

  void restart() {
    _cancelEngineWork();
    final abandoned = game.status.isOngoing ? _id : null;
    if (abandoned != null) {
      ref.read(closedGameIdsProvider.notifier).close(abandoned);
      unawaited(
        ref.read(gameRepositoryProvider).delete(abandoned).catchError((_) {}),
      );
    }
    _id = _newId();
    _announced = false;
    _createdAt = DateTime.now();
    state = GameViewState(
      game: ChessGame.standard(),
      autoRotate: state.autoRotate,
      orientation: setup.playerSide ?? Side.white,
    );
    if (setup.isComputer) {
      unawaited(_engine.newGame().catchError((_) {}));
      _maybeBotMove();
    }
  }

  /// Abandons the game: stops the engine and deletes the saved record, so
  /// it neither counts as a result nor appears under "Continue game".
  Future<void> abort() async {
    _cancelEngineWork();
    _announced = false;
    ref.read(closedGameIdsProvider.notifier).close(_id);
    try {
      await ref.read(gameRepositoryProvider).delete(_id);
    } on Object {
      // Nothing saved yet, or storage unavailable — nothing to undo.
    }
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

  String pgn() => game.toPgn(
    white: _playerName(Side.white),
    black: _playerName(Side.black),
    date: _createdAt,
  );

  String _playerName(Side side) {
    if (!setup.isComputer) return side == Side.white ? 'White' : 'Black';
    return side == setup.playerSide ? 'You' : bot!.name;
  }

  // ---------------------------------------------------------------------------
  // Persistence
  // ---------------------------------------------------------------------------

  /// Whether listeners (Home, Profile…) already know this game exists.
  bool _announced = false;

  void _persist() {
    final repo = ref.read(gameRepositoryProvider);
    final closed = ref.read(closedGameIdsProvider.notifier);
    if (game.status.isOver) {
      closed.close(_id);
    } else {
      closed.reopen(_id);
    }
    if (game.moves.isEmpty && game.resignedBy == null) {
      _announced = false;
      unawaited(repo.delete(_id).catchError((_) {}));
      return;
    }
    // Save every move, but only wake other screens when something they show
    // changes: a new game appears or the result is decided. Leaving the game
    // screen also notifies (see build()).
    final notify = !_announced || game.status.isOver;
    _announced = true;
    unawaited(
      repo
          .save(
            SavedGame.fromGame(
              id: _id,
              mode: setup.mode,
              game: game,
              createdAt: _createdAt,
              botId: setup.botId,
              playerSide: setup.playerSide,
            ),
            notify: notify,
          )
          .catchError((_) {}),
    );
  }
}

final gameControllerProvider = NotifierProvider.autoDispose
    .family<GameController, GameViewState, GameSetup>(GameController.new);
