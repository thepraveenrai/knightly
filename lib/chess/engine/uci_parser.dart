import 'package:dartchess/dartchess.dart';

import 'engine_models.dart';

/// Parses UCI engine output.
abstract final class UciParser {
  /// Parses an `info ... score ... pv ...` line. Returns `null` for info lines
  /// without a score and PV (e.g. `info string ...` or `currmove` updates), and
  /// for bound-only scores which are not final.
  ///
  /// [sideToMove] converts the engine's side-relative score to White's view.
  static EngineLine? parseInfo(String line, Side sideToMove) {
    if (!line.startsWith('info ')) return null;
    final t = line.split(RegExp(r'\s+'));
    int? depth;
    var multiPv = 1;
    int? cp;
    int? mate;
    var bound = false;
    List<String>? pv;

    for (var i = 1; i < t.length; i++) {
      switch (t[i]) {
        case 'string':
          return null;
        case 'depth':
          depth = int.tryParse(t[++i]);
        case 'multipv':
          multiPv = int.tryParse(t[++i]) ?? 1;
        case 'score':
          final kind = t[++i];
          final value = int.tryParse(t[++i]);
          if (kind == 'cp') cp = value;
          if (kind == 'mate') mate = value;
          if (i + 1 < t.length &&
              (t[i + 1] == 'lowerbound' || t[i + 1] == 'upperbound')) {
            bound = true;
            i++;
          }
        case 'pv':
          pv = t.sublist(i + 1).where((m) => m.isNotEmpty).toList();
          i = t.length;
      }
    }

    if (depth == null || pv == null || pv.isEmpty || bound) return null;
    final sign = sideToMove == Side.white ? 1 : -1;
    final Eval eval;
    if (mate != null) {
      eval = Eval.mate(mate * sign);
    } else if (cp != null) {
      eval = Eval.cp(cp * sign);
    } else {
      return null;
    }
    return EngineLine(multiPv: multiPv, depth: depth, evaluation: eval, pv: pv);
  }

  /// Parses `bestmove e2e4 [ponder e7e5]`. Returns the move, `''` for
  /// `bestmove (none)`, or `null` if [line] is not a bestmove line.
  static String? parseBestMove(String line) {
    if (!line.startsWith('bestmove')) return null;
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 2 || parts[1] == '(none)') return '';
    return parts[1];
  }
}
