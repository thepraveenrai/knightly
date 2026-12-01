/// Knightly's chess domain layer — pure Dart, no Flutter imports.
library;

export 'package:dartchess/dartchess.dart'
    show Side, Role, Piece, Square, File, Rank, Position, CastlingSide;

export 'chess_game.dart';
export 'game_status.dart';
export 'move_record.dart';

export 'engine/bots.dart';
export 'engine/chess_engine.dart';
export 'engine/engine_models.dart';
export 'engine/move_explainer.dart';
export 'engine/move_selector.dart';
export 'engine/uci_engine.dart';
export 'engine/uci_parser.dart';
