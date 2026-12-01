import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../data/providers.dart';
import '../../data/puzzle_progress.dart';
import '../../puzzles/puzzle.dart';
import '../../puzzles/puzzle_pack.dart';
import '../shared/app_board.dart';
import 'puzzle_screen.dart';

class PuzzlesScreen extends ConsumerWidget {
  const PuzzlesScreen({super.key, this.now});

  /// Injectable clock for tests.
  final DateTime? now;

  static const _icons = {
    PuzzleTheme.mateIn1: Icons.flag_outlined,
    PuzzleTheme.mateIn2: Icons.outlined_flag_rounded,
    PuzzleTheme.fork: Icons.call_split_rounded,
    PuzzleTheme.pinSkewer: Icons.push_pin_outlined,
    PuzzleTheme.discovered: Icons.flash_on_outlined,
    PuzzleTheme.mateIn3: Icons.emoji_flags_outlined,
    PuzzleTheme.sacrifice: Icons.volunteer_activism_outlined,
    PuzzleTheme.promotion: Icons.upgrade_rounded,
    PuzzleTheme.hangingPiece: Icons.back_hand_outlined,
    PuzzleTheme.endgame: Icons.hourglass_bottom_rounded,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final t = now ?? DateTime.now();
    final (stats, records) =
        ref.watch(puzzleProgressProvider).value ??
        (const PuzzleStats(), const <String, PuzzleRecord>{});
    final accuracy = stats.accuracy;

    return TabPage(
      title: 'Puzzles',
      subtitle: 'Sharpen your tactics, one position at a time.',
      children: [
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.local_fire_department_outlined,
                value: '${stats.streakOn(t)}',
                label: 'Day streak',
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.check_circle_outline_rounded,
                value: accuracy == null ? '—' : '${(accuracy * 100).round()}%',
                label: 'Accuracy',
              ),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.trending_up_rounded,
                value: '${stats.rating}',
                label: 'Rating',
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.lg),
        DailyPuzzleCard(now: t),
        const SizedBox(height: Space.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('puzzle-practice'),
            onPressed: () => context.push(
              Routes.puzzle(nextPuzzleId(ref, 'mix'), set: 'mix'),
            ),
            icon: const Icon(Icons.bolt_rounded),
            label: const Text('Practice: puzzles for your level'),
          ),
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Themes'),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: Space.sm,
          crossAxisSpacing: Space.sm,
          childAspectRatio: 1.25,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final theme in PuzzleTheme.values)
              _ThemeTile(
                theme: theme,
                icon: _icons[theme]!,
                solved: PuzzlePack.ofTheme(theme)
                    .where((p) => records[p.id]?.solved ?? false)
                    .length,
                total: PuzzlePack.ofTheme(theme).length,
                onTap: () => context.push(
                  Routes.puzzle(nextPuzzleId(ref, theme.name), set: theme.name),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.md),
        Center(
          child: Text(
            '${PuzzlePack.all.length} puzzles · includes the lichess puzzle database (CC0)',
            style: text.bodySmall,
          ),
        ),
      ],
    );
  }
}

/// Today's puzzle with its status; used on the Puzzles tab and Home.
class DailyPuzzleCard extends ConsumerWidget {
  const DailyPuzzleCard({super.key, this.now});

  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final puzzle = PuzzlePack.daily(now ?? DateTime.now());
    final records = ref.watch(puzzleProgressProvider).value?.$2 ?? const {};
    final record = records[puzzle.id];
    final game = ChessGame.fromFen(puzzle.fen);

    return KnightlyCard(
      key: const ValueKey('daily-puzzle'),
      onTap: () => context.push(Routes.puzzle(puzzle.id, set: 'daily')),
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: IgnorePointer(
              child: AppBoard(
                position: game.position,
                orientation: game.turn,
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
                const Eyebrow('Daily puzzle'),
                const SizedBox(height: Space.xxs),
                Text(puzzle.theme.title, style: text.titleLarge),
                const SizedBox(height: 2),
                Text(
                  '${game.turn == Side.white ? 'White' : 'Black'} to move',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: Space.sm),
                if (record?.solved ?? false)
                  const Tag(
                    'Solved',
                    icon: Icons.check_rounded,
                    background: Color(0x264C9B75),
                    foreground: KnightlyColors.success,
                  )
                else if (record != null)
                  const Tag.gold('Try again', icon: Icons.replay_rounded)
                else
                  const Tag.gold('Solve now', icon: Icons.play_arrow_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.theme,
    required this.icon,
    required this.solved,
    required this.total,
    required this.onTap,
  });

  final PuzzleTheme theme;
  final IconData icon;
  final int solved;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KnightlyCard(
      key: ValueKey('theme-${theme.name}'),
      onTap: onTap,
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: icon, size: 36),
              const Spacer(),
              Text('$solved/$total', style: text.labelMedium),
            ],
          ),
          const Spacer(),
          Text(
            theme.title,
            style: text.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            theme.subtitle,
            style: text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: Space.xs),
          KnightlyProgressBar(
            value: total == 0 ? 0 : solved / total,
            color: KnightlyColors.success,
            height: 4,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KnightlyCard(
      padding: const EdgeInsets.all(Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: KnightlyColors.goldDeep),
          const SizedBox(height: Space.xs),
          FittedBox(child: Text(value, style: text.headlineSmall)),
          Text(
            label,
            style: text.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
