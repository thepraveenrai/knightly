import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../core/widgets/sparkline.dart';
import '../../data/providers.dart';
import '../../data/puzzle_progress.dart';
import '../../data/saved_game.dart';
import '../../learn/lesson_catalog.dart';
import '../play/bot_avatar.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final stats = ref.watch(playerStatsProvider);
    final games = ref.watch(savedGamesProvider).value ?? const <SavedGame>[];
    final puzzleStats =
        ref.watch(puzzleProgressProvider).value?.$1 ?? const PuzzleStats();
    final lessons = ref.watch(lessonProgressProvider).value ?? const {};
    final beatenBots = {
      for (final g in games)
        if (g.playerWon == true) g.botId,
    };

    final achievements = [
      (Icons.flag_rounded, 'First Victory', stats.wins > 0),
      (Icons.sports_esports_rounded, '10 Games', stats.games >= 10),
      (
        Icons.military_tech_rounded,
        'Beat Bishop Ada',
        beatenBots.contains('ada'),
      ),
      (
        Icons.workspace_premium_rounded,
        'Beat Knightfall',
        beatenBots.contains('knightfall'),
      ),
      (Icons.extension_rounded, 'Puzzle Solver', puzzleStats.solved >= 10),
      (
        Icons.local_fire_department_rounded,
        'Week Streak',
        puzzleStats.bestStreak >= 7,
      ),
      (Icons.star_rounded, 'Flawless', lessons.values.any((r) => r.stars == 3)),
      (
        Icons.school_rounded,
        'Graduate',
        LessonCatalog.courses
            .where((c) => c.level == CourseLevel.beginner)
            .expand((c) => c.lessons)
            .every((l) => lessons.containsKey(l.id)),
      ),
    ];

    return TabPage(
      title: 'Profile',
      trailing: IconButton(
        key: const ValueKey('open-settings'),
        tooltip: 'Settings',
        onPressed: () => context.push(Routes.settings),
        icon: const Icon(Icons.settings_outlined),
      ),
      children: [
        KnightlyCard(
          child: Row(
            children: [
              const LogoMark(size: 60),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Player', style: text.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      stats.games == 0
                          ? 'Your chess journey starts here'
                          : '${stats.games} games played',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        KnightlyCard(
          padding: const EdgeInsets.symmetric(vertical: Space.md),
          child: Row(
            children: [
              _Stat(value: '${stats.games}', label: 'Games'),
              const _Divider(),
              _Stat(value: '${stats.wins}', label: 'Wins'),
              const _Divider(),
              _Stat(value: '${stats.draws}', label: 'Draws'),
              const _Divider(),
              _Stat(value: '${stats.losses}', label: 'Losses'),
            ],
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          'Wins, draws and losses count games against the computer.',
          style: text.bodySmall,
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Your progress'),
        _ProgressCard(games: games, puzzleStats: puzzleStats),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Achievements'),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: Space.sm,
          crossAxisSpacing: Space.sm,
          childAspectRatio: 0.92,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (icon, label, unlocked) in achievements)
              KnightlyCard(
                padding: const EdgeInsets.all(Space.sm),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      icon,
                      color: unlocked
                          ? KnightlyColors.gold
                          : KnightlyColors.outline,
                      size: 30,
                    ),
                    const SizedBox(height: Space.xs),
                    Flexible(
                      child: Text(
                        label,
                        overflow: TextOverflow.ellipsis,
                        style: text.labelMedium?.copyWith(
                          color: unlocked
                              ? KnightlyColors.ink
                              : KnightlyColors.inkFaint,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xl),
        SectionHeader(
          title: 'Game history',
          actionLabel: games.any((g) => g.isFinished) ? 'Clear' : null,
          onAction: () => _confirmClearHistory(context, ref, games),
        ),
        if (games.isEmpty)
          KnightlyCard(
            child: Column(
              children: [
                const Icon(
                  Icons.history_rounded,
                  color: KnightlyColors.inkFaint,
                  size: 32,
                ),
                const SizedBox(height: Space.xs),
                Text('No games yet', style: text.titleSmall),
                const SizedBox(height: 2),
                Text(
                  'Your games are saved here automatically.',
                  style: text.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          KnightlyCard(
            padding: const EdgeInsets.symmetric(vertical: Space.xs),
            child: Column(
              children: [
                for (final (i, g) in games.take(30).indexed) ...[
                  if (i > 0)
                    const Divider(indent: Space.md, endIndent: Space.md),
                  _HistoryTile(game: g),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.game});

  final SavedGame game;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bot = game.bot;
    final title = bot == null ? 'Pass & Play' : 'vs ${bot.name}';
    final moves = (game.uciMoves.length / 2).ceil();
    final d = game.updatedAt;
    final date = '${d.day}/${d.month}/${d.year}';

    final (label, color) = switch ((game.isFinished, game.playerWon)) {
      (false, _) => ('In progress', KnightlyColors.slate),
      (true, true) => ('Won', KnightlyColors.success),
      (true, false) => ('Lost', KnightlyColors.danger),
      (true, null) when game.mode == GameMode.local => (
        game.result,
        KnightlyColors.slate,
      ),
      (true, null) => ('Draw', KnightlyColors.slate),
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: Space.md),
      leading: bot == null
          ? const IconBadge(icon: Icons.people_alt_outlined, size: 38)
          : BotAvatar(bot: bot),
      title: Text(title, style: text.titleSmall),
      subtitle: Text('$date · $moves moves', style: text.bodySmall),
      trailing: Tag(
        label,
        foreground: color,
        background: color.withValues(alpha: 0.12),
      ),
      onTap: () => game.isFinished
          ? context.push(Routes.review(game.id))
          : context.push(Routes.resume(game), extra: game),
      onLongPress: () => _copyPgn(context),
    );
  }

  Future<void> _copyPgn(BuildContext context) async {
    final bot = game.bot;
    String name(Side side) => bot == null
        ? (side == Side.white ? 'White' : 'Black')
        : side == game.playerSide
        ? 'You'
        : bot.name;
    await Clipboard.setData(
      ClipboardData(
        text: game.toGame().toPgn(
          white: name(Side.white),
          black: name(Side.black),
          date: game.createdAt,
        ),
      ),
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('PGN copied to clipboard.')));
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: text.headlineSmall),
          const SizedBox(height: 2),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 32, color: KnightlyColors.outline);
}

/// Puzzle rating and game accuracy over time.
class _ProgressCard extends ConsumerWidget {
  const _ProgressCard({required this.games, required this.puzzleStats});

  final List<SavedGame> games;
  final PuzzleStats puzzleStats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final byId = {for (final g in games) g.id: g};
    final summaries = ref.watch(analysisSummariesProvider).value ?? const [];

    // The human's accuracy in reviewed games against the computer.
    final accuracy = [
      for (final s in summaries)
        if (byId[s.gameId] case final g?
            when g.mode == GameMode.computer && g.playerSide != null)
          ?(g.playerSide == Side.white ? s.white : s.black),
    ];
    final recent = accuracy.length <= 20
        ? accuracy
        : accuracy.sublist(accuracy.length - 20);
    final avg = recent.isEmpty
        ? null
        : recent.reduce((a, b) => a + b) / recent.length;

    final ratings = [
      PuzzleStats.startRating.toDouble(),
      for (final r in puzzleStats.ratingHistory) r.toDouble(),
    ];
    final ratingDelta = puzzleStats.rating - PuzzleStats.startRating;

    Widget metric({
      required String label,
      required String value,
      String? note,
      required List<double> series,
      required String empty,
      required Color color,
    }) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: Text(label, style: text.titleSmall)),
            Text(value, style: text.headlineSmall),
          ],
        ),
        if (note != null) Text(note, style: text.bodySmall),
        const SizedBox(height: Space.xs),
        if (series.length >= 2)
          Sparkline(values: series, color: color)
        else
          Text(empty, style: text.bodySmall),
      ],
    );

    return KnightlyCard(
      key: const ValueKey('progress-card'),
      child: Column(
        children: [
          metric(
            label: 'Puzzle rating',
            value: '${puzzleStats.rating}',
            note: puzzleStats.ratingHistory.isEmpty
                ? null
                : '${ratingDelta >= 0 ? '+' : ''}$ratingDelta since you started',
            series: ratings,
            empty: 'Solve puzzles to see your rating trend.',
            color: KnightlyColors.gold,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: Space.md),
            child: Divider(),
          ),
          metric(
            label: 'Game accuracy',
            value: avg == null ? '—' : '${avg.round()}%',
            note: avg == null
                ? null
                : 'Average of your last ${recent.length} reviewed '
                      '${recent.length == 1 ? 'game' : 'games'}',
            series: recent,
            empty:
                'Review your games against the computer to track '
                'your accuracy.',
            color: KnightlyColors.success,
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmClearHistory(
  BuildContext context,
  WidgetRef ref,
  List<SavedGame> games,
) async {
  final finished = games.where((g) => g.isFinished).length;
  final keepsOngoing = games.any((g) => !g.isFinished);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Clear game history?'),
      content: Text(
        'This permanently deletes your $finished finished '
        '${finished == 1 ? 'game' : 'games'} and their reviews. Your game '
        'stats and accuracy trend start over. This can\'t be undone.\n\n'
        'Puzzle and lesson progress are kept'
        '${keepsOngoing ? ', and your unfinished game stays available.' : '.'}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('confirm-clear-history'),
          style: FilledButton.styleFrom(
            backgroundColor: KnightlyColors.danger,
            minimumSize: const Size(64, 44),
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  final removed = await clearGameHistory(ref);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        'Deleted $removed ${removed == 1 ? 'game' : 'games'} from your history.',
      ),
    ),
  );
}
