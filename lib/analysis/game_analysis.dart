import 'dart:math' as math;

import '../chess/chess.dart';
import '../puzzles/puzzle.dart';

/// The engine's view of one position. Evaluations are from White's side.
final class PositionEval {
  const PositionEval({required this.eval, this.best, this.second});

  final Eval eval;

  /// Best move in UCI (null in final positions).
  final String? best;

  /// Evaluation of the second-best move, used to spot "only moves".
  final Eval? second;

  Map<String, Object?> toJson() => {
    'cp': eval.centipawns,
    'mate': eval.mate,
    'best': best,
    'cp2': second?.centipawns,
    'mate2': second?.mate,
  };

  factory PositionEval.fromJson(Map<String, Object?> j) {
    Eval? read(String cp, String mate) => j[mate] != null
        ? Eval.mate(j[mate]! as int)
        : j[cp] != null
        ? Eval.cp(j[cp]! as int)
        : null;
    return PositionEval(
      eval: read('cp', 'mate') ?? const Eval.cp(0),
      best: j['best'] as String?,
      second: read('cp2', 'mate2'),
    );
  }
}

/// How good a played move was.
enum MoveClass {
  great('Great move', '!'),
  best('Best move', '★'),
  excellent('Excellent', ''),
  good('Good', ''),
  inaccuracy('Inaccuracy', '?!'),
  mistake('Mistake', '?'),
  missedWin('Missed win', '?'),
  blunder('Blunder', '??');

  const MoveClass(this.label, this.symbol);
  final String label;
  final String symbol;

  bool get isError => index >= MoveClass.inaccuracy.index;
}

final class MoveAnalysis {
  const MoveAnalysis({
    required this.ply,
    required this.record,
    required this.cls,
    required this.winBefore,
    required this.winAfter,
    required this.explanation,
    this.bestUci,
    this.bestSan,
    this.refutationSan,
  });

  /// 0-based half-move index.
  final int ply;
  final MoveRecord record;
  final MoveClass cls;

  /// Mover's win chance before and after the move (0–100).
  final double winBefore;
  final double winAfter;
  final String explanation;

  /// The engine's preferred move when it differs from the one played.
  final String? bestUci;
  final String? bestSan;

  /// The opponent's best answer to an error.
  final String? refutationSan;

  Side get side => record.side;
  double get loss => math.max(0, winBefore - winAfter);

  double get accuracy =>
      (103.1668100711649 * math.exp(-0.04354415386753951 * loss) -
              3.166924740191411)
          .clamp(0, 100)
          .toDouble();
}

/// Something to practise, derived from the player's errors.
final class Recommendation {
  const Recommendation({
    required this.title,
    required this.body,
    this.puzzleTheme,
    this.opensLearn = false,
  });

  final String title;
  final String body;
  final PuzzleTheme? puzzleTheme;
  final bool opensLearn;
}

final class GameAnalysis {
  const GameAnalysis({
    required this.game,
    required this.evals,
    required this.moves,
  });

  final ChessGame game;

  /// One per position: start position plus after every move.
  final List<PositionEval> evals;
  final List<MoveAnalysis> moves;

  /// White's win chance after each ply (index 0 = start).
  List<double> get whiteWinSeries => [
    for (final e in evals) WinChance.of(e.eval, Side.white),
  ];

  double? accuracy(Side side) {
    final mine = moves.where((m) => m.side == side).toList();
    if (mine.isEmpty) return null;
    return mine.fold<double>(0, (s, m) => s + m.accuracy) / mine.length;
  }

  int count(Side side, MoveClass cls) =>
      moves.where((m) => m.side == side && m.cls == cls).length;

  /// The biggest swings, in game order.
  List<MoveAnalysis> get keyMoments {
    final errors = moves.where((m) => m.cls.isError).toList()
      ..sort((a, b) => b.loss.compareTo(a.loss));
    return (errors.take(3).toList()..sort((a, b) => a.ply.compareTo(b.ply)));
  }

  /// Practice suggestions for [side] (or both sides when null).
  List<Recommendation> recommendations({Side? side}) {
    final mine = [
      for (final m in moves)
        if (side == null || m.side == side) m,
    ];
    final recs = <Recommendation>[];

    final missedMates = mine.where(
      (m) =>
          m.cls.isError &&
          (evals[m.ply].eval.mate ?? 0) != 0 &&
          (evals[m.ply].eval.mate! > 0) == (m.side == Side.white),
    );
    if (missedMates.isNotEmpty) {
      recs.add(
        const Recommendation(
          title: 'Spot forced mates',
          body:
              'You had a forced checkmate and missed it. Mate puzzles train '
              'you to look for checks first.',
          puzzleTheme: PuzzleTheme.mateIn2,
        ),
      );
    }

    final hung = mine.where(
      (m) =>
          (m.cls == MoveClass.mistake || m.cls == MoveClass.blunder) &&
          (m.refutationSan?.contains('x') ?? false),
    );
    if (hung.isNotEmpty) {
      recs.add(
        Recommendation(
          title: 'Watch for loose pieces',
          body:
              '${hung.length == 1 ? 'Once' : '${hung.length} times'} your '
              'move let the opponent capture material. Before each move, '
              'check what your opponent can take. Fork puzzles sharpen this.',
          puzzleTheme: PuzzleTheme.fork,
        ),
      );
    }

    final openingSlips = mine.where(
      (m) => m.cls.isError && m.record.moveNumber <= 10,
    );
    if (openingSlips.length >= 2) {
      recs.add(
        const Recommendation(
          title: 'Strengthen your opening',
          body:
              'Several errors came in the first ten moves. Develop knights '
              'and bishops, control the centre and castle early.',
          opensLearn: true,
        ),
      );
    }

    if (recs.isEmpty && mine.isNotEmpty) {
      final acc = mine.fold<double>(0, (s, m) => s + m.accuracy) / mine.length;
      recs.add(
        Recommendation(
          title: acc >= 85 ? 'Excellent play' : 'Keep practising',
          body: acc >= 85
              ? 'Very few errors. Ready for a stronger opponent?'
              : 'Daily puzzles are the fastest way to sharpen your tactics.',
          puzzleTheme: acc >= 85 ? null : PuzzleTheme.fork,
        ),
      );
    }
    return recs;
  }
}

/// Engine score → chance of winning (0–100) for a side.
abstract final class WinChance {
  static double of(Eval eval, Side side) {
    final mate = eval.mate;
    if (mate != null) {
      final whiteMates = mate > 0;
      return (whiteMates == (side == Side.white)) ? 100 : 0;
    }
    final cp = eval.scoreFor(side).clamp(-1000, 1000);
    return 50 + 50 * (2 / (1 + math.exp(-0.00368208 * cp)) - 1);
  }
}

/// Turns engine evaluations into a classified, explained [GameAnalysis].
abstract final class GameAnalyzer {
  /// Evaluation of a final position (no engine needed).
  static PositionEval? terminal(ChessGame g) {
    final pos = g.position;
    if (pos.isCheckmate) {
      // The side to move is mated.
      return PositionEval(eval: Eval.mate(pos.turn == Side.white ? -1 : 1));
    }
    if (g.status.isDraw) return const PositionEval(eval: Eval.cp(0));
    return null;
  }

  static GameAnalysis classify(ChessGame game, List<PositionEval> evals) {
    assert(evals.length == game.moves.length + 1);
    final moves = <MoveAnalysis>[];
    for (var i = 0; i < game.moves.length; i++) {
      moves.add(_classifyMove(game, evals, i));
    }
    return GameAnalysis(game: game, evals: evals, moves: moves);
  }

  static MoveAnalysis _classifyMove(
    ChessGame game,
    List<PositionEval> evals,
    int i,
  ) {
    final record = game.moves[i];
    final side = record.side;
    final before = evals[i];
    final after = evals[i + 1];
    final wb = WinChance.of(before.eval, side);
    final wa = WinChance.of(after.eval, side);
    final loss = math.max(0.0, wb - wa);
    final played = record.uci;
    final isBest = before.best == null || played == before.best;

    final MoveClass cls;
    if (record.isCheckmate) {
      cls = MoveClass.best;
    } else if (isBest) {
      final second = before.second;
      final onlyMove =
          second != null && wb < 90 && WinChance.of(second, side) <= wb - 20;
      cls = onlyMove ? MoveClass.great : MoveClass.best;
    } else if (wb >= 85 && wa <= 65) {
      cls = MoveClass.missedWin;
    } else if (loss < 2) {
      cls = MoveClass.excellent;
    } else if (loss < 5) {
      cls = MoveClass.good;
    } else if (loss < 10) {
      cls = MoveClass.inaccuracy;
    } else if (loss < 20) {
      cls = MoveClass.mistake;
    } else {
      cls = MoveClass.blunder;
    }

    final position = game.truncate(i);
    String? bestSan;
    String? bestExplain;
    if (!isBest && before.best != null) {
      final b = position.playUci(before.best!);
      if (b != null) {
        bestSan = b.lastMove!.san;
        bestExplain = MoveExplainer.explain(
          game: position,
          move: b.lastMove!,
        ).split(' Engine evaluation').first;
      }
    }

    String? refutationSan;
    String? refutationText;
    if (cls.isError && after.best != null) {
      final afterGame = game.truncate(i + 1);
      final r = afterGame.playUci(after.best!);
      if (r != null) {
        final reply = r.lastMove!;
        refutationSan = reply.san;
        final mate = after.eval.mate;
        if (mate != null && (mate > 0) != (side == Side.white)) {
          refutationText =
              'It allows ${reply.san} with a forced mate in ${mate.abs()}.';
        } else if (reply.captured != null) {
          refutationText =
              'It allows ${reply.san}, winning your ${_name(reply.captured!.role)}.';
        } else {
          refutationText = 'Your opponent can answer with ${reply.san}.';
        }
      }
    }

    final explanation = switch (cls) {
      MoveClass.great =>
        'The only good move here! ${MoveExplainer.explain(game: position, move: record).split(' Engine evaluation').first}',
      MoveClass.best =>
        record.isCheckmate
            ? 'Checkmate — game over.'
            : MoveExplainer.explain(
                game: position,
                move: record,
              ).split(' Engine evaluation').first,
      MoveClass.excellent || MoveClass.good =>
        'A solid move.${bestSan == null ? '' : ' $bestSan was slightly more precise.'}',
      _ => [
        ?refutationText,
        if (bestSan != null) 'Better was $bestSan: $bestExplain',
      ].join(' '),
    };

    return MoveAnalysis(
      ply: i,
      record: record,
      cls: cls,
      winBefore: wb,
      winAfter: wa,
      explanation: explanation,
      bestUci: isBest ? null : before.best,
      bestSan: bestSan,
      refutationSan: refutationSan,
    );
  }

  static String _name(Role r) => switch (r) {
    Role.pawn => 'pawn',
    Role.knight => 'knight',
    Role.bishop => 'bishop',
    Role.rook => 'rook',
    Role.queen => 'queen',
    Role.king => 'king',
  };
}
