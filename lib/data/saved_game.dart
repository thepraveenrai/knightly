import '../chess/chess.dart';

enum GameMode { local, computer }

/// A game as stored on the device. Moves are kept as UCI so the full
/// [ChessGame] (with SAN, captures, positions) can be rebuilt exactly.
final class SavedGame {
  const SavedGame({
    required this.id,
    required this.mode,
    required this.startFen,
    required this.uciMoves,
    required this.createdAt,
    required this.updatedAt,
    this.botId,
    this.playerSide,
    this.result = '*',
    this.endReason,
    this.winner,
    this.resignedBy,
  });

  final String id;
  final GameMode mode;

  /// Bot opponent (computer games only).
  final String? botId;

  /// The human's colour (computer games only).
  final Side? playerSide;

  final String startFen;
  final List<String> uciMoves;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// PGN result: `1-0`, `0-1`, `½-½` or `*` while ongoing.
  final String result;
  final GameEndReason? endReason;
  final Side? winner;
  final Side? resignedBy;

  bool get isFinished => result != '*';

  BotProfile? get bot => botId == null ? null : Bots.byId(botId!);

  /// Did the human win? (`null` for draws, ongoing and local games.)
  bool? get playerWon {
    if (mode != GameMode.computer || !isFinished || winner == null) return null;
    return winner == playerSide;
  }

  ChessGame toGame() {
    final game = ChessGame.fromUciMoves(startFen, uciMoves);
    return resignedBy == null ? game : game.resign(resignedBy!);
  }

  factory SavedGame.fromGame({
    required String id,
    required GameMode mode,
    required ChessGame game,
    required DateTime createdAt,
    DateTime? updatedAt,
    String? botId,
    Side? playerSide,
  }) {
    final status = game.status;
    return SavedGame(
      id: id,
      mode: mode,
      botId: botId,
      playerSide: playerSide,
      startFen: game.startFen,
      uciMoves: game.uciMoves,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
      result: status.result,
      endReason: status.reason,
      winner: status.winner,
      resignedBy: game.resignedBy,
    );
  }

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'botId': botId,
    'playerSide': playerSide?.name,
    'startFen': startFen,
    'uciMoves': uciMoves,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'result': result,
    'finished': isFinished,
    'endReason': endReason?.name,
    'winner': winner?.name,
    'resignedBy': resignedBy?.name,
  };

  factory SavedGame.fromJson(String id, Map<String, Object?> json) {
    Side? side(Object? v) => v == null ? null : Side.values.byName(v as String);
    return SavedGame(
      id: id,
      mode: GameMode.values.byName(json['mode']! as String),
      botId: json['botId'] as String?,
      playerSide: side(json['playerSide']),
      startFen: json['startFen']! as String,
      uciMoves: [
        for (final m in json['uciMoves']! as List<Object?>) m! as String,
      ],
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt']! as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt']! as int),
      result: json['result'] as String? ?? '*',
      endReason: json['endReason'] == null
          ? null
          : GameEndReason.values.byName(json['endReason']! as String),
      winner: side(json['winner']),
      resignedBy: side(json['resignedBy']),
    );
  }
}

/// Aggregate statistics for the Profile screen.
final class PlayerStats {
  const PlayerStats({
    this.games = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
  });

  /// Finished games of any mode.
  final int games;

  /// Results against the computer.
  final int wins;
  final int losses;
  final int draws;

  factory PlayerStats.from(Iterable<SavedGame> all) {
    var games = 0, wins = 0, losses = 0, draws = 0;
    for (final g in all) {
      if (!g.isFinished) continue;
      games++;
      if (g.mode != GameMode.computer) continue;
      switch (g.playerWon) {
        case true:
          wins++;
        case false:
          losses++;
        case null:
          draws++;
      }
    }
    return PlayerStats(games: games, wins: wins, losses: losses, draws: draws);
  }
}
