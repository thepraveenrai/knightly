import 'dart:async';

import 'package:knightly/features/play/bot_avatar.dart';

/// Applies to every test: keep idle animations off so `pumpAndSettle`
/// can settle.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  BotAvatar.animate = false;
  await testMain();
}
