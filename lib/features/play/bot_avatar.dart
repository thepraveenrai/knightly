import 'package:material_ui/material_ui.dart';

import '../../chess/chess.dart';
import '../../core/theme/knightly_colors.dart';

/// Bot portrait tints, light to dark as strength rises.
const _botTints = [
  KnightlyColors.goldSoft,
  KnightlyColors.gold,
  KnightlyColors.success,
  KnightlyColors.slate,
  KnightlyColors.navySoft,
  KnightlyColors.navy,
];

/// A bot's monogram portrait.
class BotAvatar extends StatelessWidget {
  const BotAvatar({
    super.key,
    required this.bot,
    this.size = 38,
    this.active = false,
  });

  final BotProfile bot;
  final double size;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final index = Bots.all.indexWhere((b) => b.id == bot.id).clamp(0, 5);
    final tint = _botTints[index];
    final lightTint = index < 2;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: active ? KnightlyColors.gold : Colors.transparent,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        bot.name.replaceAll('The ', '').characters.first,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: size * 0.42,
          color: lightTint ? KnightlyColors.navy : KnightlyColors.ivory,
        ),
      ),
    );
  }
}
