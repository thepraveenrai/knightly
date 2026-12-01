import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'chessboard/piece_colors.dart';
import 'chessboard/piece_set.dart';
import 'data/settings.dart';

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
  });

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  final prefs = await SharedPreferences.getInstance();
  // Warm the chosen piece artwork so the first board appears fully drawn.
  await PieceSets.precache(
    BoardSettings.effective(
      PieceSets.byId(prefs.getString(BoardSettingsController.kPieces)),
      PieceColors.byId(prefs.getString(BoardSettingsController.kColors)),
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
