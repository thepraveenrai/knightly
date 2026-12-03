import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../chess/chess.dart';
import '../chessboard/piece_colors.dart';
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
    this.baseSet = PieceSets.knightly,
    this.pieceColors = PieceColors.original,
    this.showCoordinates = true,
    this.showLegalMoves = true,
    this.haptics = true,
    this.sound = true,
  });

  final BoardTheme boardTheme;

  /// The chosen piece design, in its own colours.
  final PieceSet baseSet;

  /// The chosen colour scheme (applies to recolourable sets).
  final PieceColors pieceColors;
  final bool showCoordinates;
  final bool showLegalMoves;

  /// Vibration feedback on moves.
  final bool haptics;

  /// Move sound effects.
  final bool sound;

  /// The set to draw with: [baseSet] in [pieceColors] when supported.
  PieceSet get pieceSet => effective(baseSet, pieceColors);

  static final _memo = <(String, String), PieceSet>{};

  /// Cached so every board shares one instance (stable identity means no
  /// needless repaints or SVG reloads).
  static PieceSet effective(PieceSet set, PieceColors colors) =>
      !set.supportsColors || colors == PieceColors.original
      ? set
      : _memo.putIfAbsent((set.id, colors.id), () => set.withColors(colors));

  BoardSettings copyWith({
    BoardTheme? boardTheme,
    PieceSet? baseSet,
    PieceColors? pieceColors,
    bool? showCoordinates,
    bool? showLegalMoves,
    bool? haptics,
    bool? sound,
  }) => BoardSettings(
    boardTheme: boardTheme ?? this.boardTheme,
    baseSet: baseSet ?? this.baseSet,
    pieceColors: pieceColors ?? this.pieceColors,
    showCoordinates: showCoordinates ?? this.showCoordinates,
    showLegalMoves: showLegalMoves ?? this.showLegalMoves,
    haptics: haptics ?? this.haptics,
    sound: sound ?? this.sound,
  );
}

class BoardSettingsController extends Notifier<BoardSettings> {
  static const kBoard = 'board.theme';
  static const kPieces = 'board.pieces';
  static const kColors = 'board.pieceColors';
  static const _kCoords = 'board.coordinates';
  static const _kLegal = 'board.legalMoves';
  static const _kHaptics = 'board.haptics';
  static const _kSound = 'board.sound';

  SettingsStore get _store => ref.read(settingsStoreProvider);

  @override
  BoardSettings build() {
    final s = ref.watch(settingsStoreProvider);
    return BoardSettings(
      boardTheme: BoardTheme.byId(s.getString(kBoard)),
      baseSet: PieceSets.byId(s.getString(kPieces)),
      pieceColors: PieceColors.byId(s.getString(kColors)),
      showCoordinates: s.getBool(_kCoords) ?? true,
      showLegalMoves: s.getBool(_kLegal) ?? true,
      haptics: s.getBool(_kHaptics) ?? true,
      sound: s.getBool(_kSound) ?? true,
    );
  }

  void setBoardTheme(BoardTheme theme) {
    state = state.copyWith(boardTheme: theme);
    unawaited(_store.setString(kBoard, theme.id));
  }

  void setPieceSet(PieceSet pieces) {
    state = state.copyWith(baseSet: pieces);
    unawaited(PieceSets.precache(state.pieceSet));
    unawaited(_store.setString(kPieces, pieces.id));
  }

  void setPieceColors(PieceColors colors) {
    state = state.copyWith(pieceColors: colors);
    unawaited(PieceSets.precache(state.pieceSet));
    unawaited(_store.setString(kColors, colors.id));
  }

  void setShowCoordinates(bool value) {
    state = state.copyWith(showCoordinates: value);
    unawaited(_store.setBool(_kCoords, value));
  }

  void setShowLegalMoves(bool value) {
    state = state.copyWith(showLegalMoves: value);
    unawaited(_store.setBool(_kLegal, value));
  }

  void setHaptics(bool value) {
    state = state.copyWith(haptics: value);
    unawaited(_store.setBool(_kHaptics, value));
  }

  void setSound(bool value) {
    state = state.copyWith(sound: value);
    unawaited(_store.setBool(_kSound, value));
  }
}

final boardSettingsProvider =
    NotifierProvider<BoardSettingsController, BoardSettings>(
      BoardSettingsController.new,
    );

/// The custom bot's last chosen rating, remembered between sessions.
final customBotRatingProvider = NotifierProvider<CustomBotRating, int>(
  CustomBotRating.new,
);

class CustomBotRating extends Notifier<int> {
  static const key = 'customBotRating';

  @override
  int build() {
    final saved = int.tryParse(
      ref.read(settingsStoreProvider).getString(key) ?? '',
    );
    return Bots.clampCustom(saved ?? Bots.customDefault);
  }

  void set(int rating) {
    final r = Bots.clampCustom(rating);
    if (r == state) return;
    state = r;
    unawaited(ref.read(settingsStoreProvider).setString(key, '$r'));
  }
}
