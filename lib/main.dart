import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/sound/move_sounds.dart';
import 'chessboard/piece_colors.dart';
import 'chessboard/piece_set.dart';
import 'data/settings.dart';
import 'puzzles/puzzle_pack.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Knightly is fully offline: fonts ship in assets/google_fonts and are never
  // fetched from the network.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final family in ['Fraunces', 'Inter']) {
      final text = await rootBundle.loadString(
        'assets/licenses/OFL-$family.txt',
      );
      yield LicenseEntryWithLineBreaks([family], text);
    }
    yield LicenseEntryWithLineBreaks([
      'Chess pieces',
    ], await rootBundle.loadString('assets/licenses/PIECES.txt'));
    yield LicenseEntryWithLineBreaks([
      'Puzzles',
    ], await rootBundle.loadString('assets/licenses/PUZZLES.txt'));
    yield LicenseEntryWithLineBreaks([
      'Sound effects',
    ], await rootBundle.loadString('assets/licenses/SOUNDS.txt'));
  });

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  // ~4,000 puzzles from the lichess database (CC0), bundled for offline use.
  try {
    PuzzlePack.loadBundled(
      await rootBundle.loadString('assets/puzzles/lichess_pack.tsv'),
    );
  } on Object {
    // The curated puzzles remain available.
  }

  final prefs = await SharedPreferences.getInstance();
  // Warm the chosen piece artwork so the first board appears fully drawn.
  await PieceSets.precache(
    BoardSettings.effective(
      PieceSets.byId(prefs.getString(BoardSettingsController.kPieces)),
      PieceColors.byId(prefs.getString(BoardSettingsController.kColors)),
    ),
  );
  // Load move sounds in the background; play is a no-op until ready.
  unawaited(
    PooledSoundPlayer.create().then(
      (player) => MoveSounds.player = player,
      onError: (Object _) {},
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        settingsStoreProvider.overrideWithValue(PrefsSettingsStore(prefs)),
      ],
      child: const KnightlyApp(),
    ),
  );
}
