import 'package:material_ui/material_ui.dart';

import '../../../chess/chess.dart';
import '../../../core/theme/knightly_colors.dart';
import '../../../core/theme/knightly_spacing.dart';
import '../../../core/widgets/common.dart';

Future<void> showGameOverSheet(
  BuildContext context, {
  required GameStatus status,
  required int moveCount,
  required VoidCallback onRematch,
  VoidCallback? onUndo,
  VoidCallback? onReview,
  VoidCallback? onGoHome,
  Side? playerSide,
  String? opponentName,
}) async {
  final result = await showModalBottomSheet<Object>(
    context: context,
    // Size to the content (scrolls if a small screen can't fit it).
    isScrollControlled: true,
    builder: (context) => _GameOverSheet(
      status: status,
      moveCount: moveCount,
      onRematch: onRematch,
      onUndo: onUndo,
      onReview: onReview,
      onGoHome: onGoHome,
      playerSide: playerSide,
      opponentName: opponentName,
    ),
  );
  // Leave the game only once the sheet has fully closed, so the two
  // animations don't overlap.
  if (identical(result, _goHome)) onGoHome?.call();
}

/// Sheet result meaning "go home after closing".
const Object _goHome = Object();

class _GameOverSheet extends StatelessWidget {
  const _GameOverSheet({
    required this.status,
    required this.moveCount,
    required this.onRematch,
    this.onUndo,
    this.onReview,
    this.onGoHome,
    this.playerSide,
    this.opponentName,
  });

  final GameStatus status;
  final int moveCount;
  final VoidCallback onRematch;
  final VoidCallback? onUndo;
  final VoidCallback? onReview;
  final VoidCallback? onGoHome;

  /// Set for games against the computer.
  final Side? playerSide;
  final String? opponentName;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final winner = status.winner;
    final title = switch ((winner, playerSide)) {
      (null, _) => 'Draw',
      (final w?, final p?) when w == p => 'You won!',
      (_, _?) => '${opponentName ?? 'Opponent'} wins',
      (final w?, null) => '${w == Side.white ? 'White' : 'Black'} wins',
    };
    final fullMoves = (moveCount / 2).ceil();

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconBadge(
                icon: winner == null
                    ? Icons.handshake_outlined
                    : Icons.emoji_events_rounded,
                background: const Color(0x33C8A96B),
                foreground: KnightlyColors.goldDeep,
                size: 64,
              ),
              const SizedBox(height: Space.md),
              Eyebrow(status.headline),
              const SizedBox(height: Space.xs),
              Text(title, style: text.displaySmall),
              const SizedBox(height: Space.xs),
              Text(
                status.explanation,
                style: text.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xs),
              Text(
                '${status.result}  ·  $fullMoves ${fullMoves == 1 ? 'move' : 'moves'}',
                style: text.labelMedium?.copyWith(
                  color: KnightlyColors.inkFaint,
                ),
              ),
              const SizedBox(height: Space.lg),
              if (onReview != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('review-game'),
                    onPressed: () {
                      Navigator.pop(context);
                      onReview!();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: KnightlyColors.gold,
                      foregroundColor: KnightlyColors.navy,
                    ),
                    icon: const Icon(Icons.insights_rounded),
                    label: const Text('Review game'),
                  ),
                ),
                const SizedBox(height: Space.sm),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        onRematch();
                      },
                      icon: const Icon(Icons.replay_rounded),
                      label: const Text('Play again'),
                    ),
                  ),
                  if (onUndo != null) ...[
                    const SizedBox(width: Space.sm),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          onUndo!();
                        },
                        child: const Text('Take back'),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: Space.xs),
              Row(
                children: [
                  if (onGoHome != null)
                    Expanded(
                      child: TextButton.icon(
                        key: const ValueKey('go-home'),
                        onPressed: () => Navigator.pop(context, _goHome),
                        icon: const Icon(Icons.home_rounded),
                        label: const Text('Go Home'),
                      ),
                    ),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('View board'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
