import 'package:material_ui/material_ui.dart';

import '../../../chess/chess.dart';
import '../../../chessboard/piece_set.dart';
import '../../../core/theme/knightly_colors.dart';
import '../../../core/theme/knightly_spacing.dart';

/// Name, captured pieces, material edge and a turn indicator for one side.
class PlayerBar extends StatelessWidget {
  const PlayerBar({
    super.key,
    required this.side,
    required this.name,
    required this.game,
    this.avatar,
    this.thinking = false,
    this.pieceSet = const GlyphPieceSet(),
  });

  final Side side;
  final String name;
  final ChessGame game;

  /// Replaces the default knight avatar (e.g. with a bot portrait).
  final Widget? avatar;

  /// Shows a "Thinking" indicator instead of "To move".
  final bool thinking;
  final PieceSet pieceSet;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final status = game.status;
    final toMove = status.isOngoing && game.turn == side;
    final inCheck = toMove && game.isCheck;
    final won = status.isOver && status.winner == side;

    final balance = game.materialBalance * (side == Side.white ? 1 : -1);
    final captured = [...game.capturedBy(side)]
      ..sort(
        (a, b) => ChessGame.pieceValues[b.role]!.compareTo(
          ChessGame.pieceValues[a.role]!,
        ),
      );

    return AnimatedContainer(
      duration: Motion.medium,
      curve: Motion.curve,
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 10),
      decoration: BoxDecoration(
        color: toMove ? KnightlyColors.surface : Colors.transparent,
        borderRadius: Radii.tile,
        border: Border.all(
          color: toMove ? KnightlyColors.gold : Colors.transparent,
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          avatar ?? _Avatar(side: side, active: toMove),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        style: text.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (won) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 18,
                        color: KnightlyColors.gold,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                SizedBox(
                  height: 18,
                  child: Row(
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const NeverScrollableScrollPhysics(),
                          child: Row(
                            children: [
                              for (final p in captured)
                                Align(
                                  widthFactor: 0.72,
                                  child: pieceSet.build(p, 18),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (balance > 0)
                        Padding(
                          padding: const EdgeInsets.only(left: 6),
                          child: Text('+$balance', style: text.labelMedium),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AnimatedSwitcher(
            duration: Motion.fast,
            child: toMove
                ? _TurnPill(
                    key: ValueKey((inCheck, thinking)),
                    label: thinking
                        ? 'Thinking…'
                        : inCheck
                        ? 'Check'
                        : 'To move',
                    color: inCheck
                        ? KnightlyColors.danger
                        : KnightlyColors.navy,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.side, required this.active});

  final Side side;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final white = side == Side.white;
    return AnimatedContainer(
      duration: Motion.medium,
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: white ? KnightlyColors.surface : KnightlyColors.navy,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? KnightlyColors.gold : KnightlyColors.outline,
          width: active ? 2 : 1,
        ),
      ),
      child: Center(
        child: Text(
          white ? '♘︎' : '♞︎',
          style: TextStyle(
            fontSize: 22,
            height: 1,
            fontFamilyFallback: chessGlyphFonts,
            color: white ? KnightlyColors.navy : KnightlyColors.ivory,
          ),
        ),
      ),
    );
  }
}

class _TurnPill extends StatelessWidget {
  const _TurnPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: color, borderRadius: Radii.chip),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(color: KnightlyColors.ivory, fontSize: 12),
      ),
    );
  }
}
