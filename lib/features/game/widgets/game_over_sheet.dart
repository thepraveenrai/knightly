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
  Side? playerSide,
  String? opponentName,
}) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (context) => _GameOverSheet(
      status: status,
      moveCount: moveCount,
      onRematch: onRematch,
      onUndo: onUndo,
      playerSide: playerSide,
      opponentName: opponentName,
    ),
  );
}

class _GameOverSheet extends StatelessWidget {
  const _GameOverSheet({
    required this.status,
    required this.moveCount,
    required this.onRematch,
    this.onUndo,
    this.playerSide,
    this.opponentName,
  });

  final GameStatus status;
  final int moveCount;
  final VoidCallback onRematch;
  final VoidCallback? onUndo;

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
              style: text.labelMedium?.copyWith(color: KnightlyColors.inkFaint),
            ),
            const SizedBox(height: Space.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onRematch();
                },
                icon: const Icon(Icons.replay_rounded),
                label: const Text('Play again'),
              ),
            ),
            const SizedBox(height: Space.sm),
            Row(
              children: [
                if (onUndo != null) ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        onUndo!();
                      },
                      child: const Text('Take back'),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                ],
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('View board'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.sm),
            Text(
              'Game review with move-by-move insights arrives soon.',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
