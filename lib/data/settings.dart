import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../chessboard/piece_set.dart';
import '../core/theme/board_theme.dart';

/// Minimal key-value storage for preferences.
abstract interface class SettingsStore {
  String? getString(String key);
  bool? getBool(String key);
  Future<void> setString(String key, String value);
  Future<void> setBool(String key, bool value);
}

/// In-memory store (default; used by tests).
class MemorySettingsStore implements SettingsStore {
  final _values = <String, Object>{};

  @override
  String? getString(String key) => _values[key] as String?;
  @override
  bool? getBool(String key) => _values[key] as bool?;
  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;
  @override
  Future<void> setBool(String key, bool value) async => _values[key] = value;
}

/// Store backed by the platform's SharedPreferences.
class PrefsSettingsStore implements SettingsStore {
  PrefsSettingsStore(this._prefs);
  final SharedPreferences _prefs;

  @override
  String? getString(String key) => _prefs.getString(key);
  @override
  bool? getBool(String key) => _prefs.getBool(key);
  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
  @override
  Future<void> setBool(String key, bool value) => _prefs.setBool(key, value);
}

/// Overridden in `main()` with a [PrefsSettingsStore].
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => MemorySettingsStore(),
);

/// How boards look across the app.
final class BoardSettings {
  const BoardSettings({
    this.boardTheme = BoardTheme.ivorySlate,
    this.pieceSet = PieceSets.knightly,
    this.showCoordinates = true,
    this.showLegalMoves = true,
  });

  final BoardTheme boardTheme;
  final PieceSet pieceSet;
  final bool showCoordinates;
  final bool showLegalMoves;

  BoardSettings copyWith({
    BoardTheme? boardTheme,
    PieceSet? pieceSet,
    bool? showCoordinates,
    bool? showLegalMoves,
  }) => BoardSettings(
    boardTheme: boardTheme ?? this.boardTheme,
    pieceSet: pieceSet ?? this.pieceSet,
    showCoordinates: showCoordinates ?? this.showCoordinates,
    showLegalMoves: showLegalMoves ?? this.showLegalMoves,
  );
}

class BoardSettingsController extends Notifier<BoardSettings> {
  static const _kBoard = 'board.theme';
  static const _kPieces = 'board.pieces';
  static const _kCoords = 'board.coordinates';
  static const _kLegal = 'board.legalMoves';

  SettingsStore get _store => ref.read(settingsStoreProvider);

  @override
  BoardSettings build() {
    final s = ref.watch(settingsStoreProvider);
    return BoardSettings(
      boardTheme: BoardTheme.byId(s.getString(_kBoard)),
      pieceSet: PieceSets.byId(s.getString(_kPieces)),
      showCoordinates: s.getBool(_kCoords) ?? true,
      showLegalMoves: s.getBool(_kLegal) ?? true,
    );
  }

  void setBoardTheme(BoardTheme theme) {
    state = state.copyWith(boardTheme: theme);
    unawaited(_store.setString(_kBoard, theme.id));
  }

  void setPieceSet(PieceSet pieces) {
    state = state.copyWith(pieceSet: pieces);
    unawaited(PieceSets.precache(pieces));
    unawaited(_store.setString(_kPieces, pieces.id));
  }

  void setShowCoordinates(bool value) {
    state = state.copyWith(showCoordinates: value);
    unawaited(_store.setBool(_kCoords, value));
  }

  void setShowLegalMoves(bool value) {
    state = state.copyWith(showLegalMoves: value);
    unawaited(_store.setBool(_kLegal, value));
  }
}

final boardSettingsProvider =
    NotifierProvider<BoardSettingsController, BoardSettings>(
      BoardSettingsController.new,
    );
