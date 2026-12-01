import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../shared/app_board.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../data/providers.dart';
import '../../data/saved_game.dart';

/// "Continue your game" card; renders nothing when there is no game to resume.
class ContinueGameCard extends ConsumerWidget {
  const ContinueGameCard({super.key, this.bottomSpacing = 0});

  final double bottomSpacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(ongoingGameProvider);
    if (saved == null) return const SizedBox.shrink();

    final text = Theme.of(context).textTheme;
    final game = ref.watch(ongoingGamePreviewProvider) ?? saved.toGame();
    final opponent = saved.mode == GameMode.computer
        ? 'vs ${saved.bot!.name}'
        : 'Pass & Play';
    final yourTurn =
        saved.mode == GameMode.local || game.turn == saved.playerSide;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: KnightlyCard(
        key: const ValueKey('continue-game'),
        padding: const EdgeInsets.all(Space.md),
        onTap: () => context.push(Routes.resume(saved), extra: saved),
        child: Row(
          children: [
            SizedBox(
              width: 84,
              child: IgnorePointer(
                child: AppBoard(
                  position: game.position,
                  orientation: saved.playerSide ?? Side.white,
                  showCoordinates: false,
                  animate: false,
                ),
              ),
            ),
            const SizedBox(width: Space.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Eyebrow('Continue game'),
                  const SizedBox(height: Space.xxs),
                  Text(opponent, style: text.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Move ${game.position.fullmoves} · '
                    '${yourTurn ? 'Your move' : 'Their move'}',
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.play_arrow_rounded,
              color: KnightlyColors.goldDeep,
              size: 28,
            ),
          ],
        ),
      ),
    );
  }
}
