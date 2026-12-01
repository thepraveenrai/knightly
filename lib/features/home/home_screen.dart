import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../chessboard/chessboard.dart';
import '../shared/app_board.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../data/providers.dart';
import '../../learn/lesson_catalog.dart';
import 'chess_tips.dart';
import 'continue_game_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.now});

  /// Injectable clock for tests.
  final DateTime? now;

  String _greeting(DateTime t) => switch (t.hour) {
    < 5 => 'Good evening',
    < 12 => 'Good morning',
    < 17 => 'Good afternoon',
    _ => 'Good evening',
  };

  @override
  Widget build(BuildContext context) {
    final t = now ?? DateTime.now();
    return TabPage(
      title: _greeting(t),
      subtitle: 'Every move makes you better.',
      trailing: const LogoMark(),
      children: [
        const ContinueGameCard(bottomSpacing: Space.md),
        _QuickPlayCard(
          onPlayComputer: () => context.push(Routes.computerSetup),
          onPassAndPlay: () => context.push(Routes.localGame),
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Today'),
        _DailyPuzzleCard(onTap: () => context.go(Routes.puzzles)),
        const SizedBox(height: Space.md),
        _TipCard(tip: ChessTips.forDay(t)),
        const SizedBox(height: Space.xl),
        SectionHeader(
          title: 'Continue learning',
          actionLabel: 'All courses',
          onAction: () => context.go(Routes.learn),
        ),
        const _ContinueLearningCard(),
      ],
    );
  }
}

class _QuickPlayCard extends StatelessWidget {
  const _QuickPlayCard({
    required this.onPlayComputer,
    required this.onPassAndPlay,
  });

  final VoidCallback onPlayComputer;
  final VoidCallback onPassAndPlay;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KnightlyCard(
      tone: KnightlyCardTone.dark,
      padding: const EdgeInsets.all(Space.lg),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // A large, faint knight watermark for brand presence.
          Positioned(
            right: -12,
            top: -18,
            child: Text(
              '♞︎',
              style: TextStyle(
                fontSize: 120,
                height: 1,
                fontFamilyFallback: chessGlyphFonts,
                color: KnightlyColors.gold.withValues(alpha: 0.12),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Quick play', color: KnightlyColors.gold),
              const SizedBox(height: Space.xs),
              Text(
                'Ready for a game?',
                style: text.headlineMedium?.copyWith(
                  color: KnightlyColors.ivory,
                ),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                'Six bots from beginner to master,\nall on your device.',
                style: text.bodyMedium?.copyWith(
                  color: KnightlyColors.ivory.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: Space.lg),
              Wrap(
                spacing: Space.sm,
                runSpacing: Space.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onPlayComputer,
                    style: FilledButton.styleFrom(
                      backgroundColor: KnightlyColors.gold,
                      foregroundColor: KnightlyColors.navy,
                    ),
                    icon: const Icon(Icons.memory_rounded),
                    label: const Text('Play Computer'),
                  ),
                  OutlinedButton(
                    onPressed: onPassAndPlay,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KnightlyColors.ivory,
                      side: BorderSide(
                        color: KnightlyColors.ivory.withValues(alpha: 0.35),
                      ),
                    ),
                    child: const Text('Pass & Play'),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DailyPuzzleCard extends StatelessWidget {
  const _DailyPuzzleCard({required this.onTap});

  final VoidCallback onTap;

  static final _preview = ChessGame.fromFen(
    '6k1/5ppp/8/8/8/8/5PPP/3R2K1 w - - 0 1',
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KnightlyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        children: [
          SizedBox(
            width: 112,
            child: IgnorePointer(
              child: AppBoard(
                position: _preview.position,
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
                Text('Mate in one', style: text.titleLarge),
                const SizedBox(height: 2),
                Text('White to move', style: text.bodyMedium),
                const SizedBox(height: Space.sm),
                const Tag.gold('Coming soon', icon: Icons.schedule_rounded),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final ChessTip tip;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KnightlyCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const IconBadge(
            icon: Icons.lightbulb_outline_rounded,
            background: Color(0x264C9B75),
            foreground: KnightlyColors.success,
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('Tip of the day', color: KnightlyColors.success),
                const SizedBox(height: Space.xxs),
                Text(tip.title, style: text.titleMedium),
                const SizedBox(height: Space.xxs),
                Text(tip.body, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueLearningCard extends ConsumerWidget {
  const _ContinueLearningCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final next = ref.watch(nextLessonProvider);
    final progress = ref.watch(lessonProgressProvider).value ?? const {};
    final course = next == null ? null : LessonCatalog.courseOf(next.id);
    final done = course == null
        ? 0
        : course.lessons.where((l) => progress.containsKey(l.id)).length;

    return KnightlyCard(
      key: const ValueKey('continue-learning'),
      onTap: () => next == null
          ? context.go(Routes.learn)
          : context.push(Routes.lesson(next.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const IconBadge(icon: Icons.school_outlined),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      next?.title ?? 'All lessons complete',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      course == null
                          ? 'Replay any lesson to earn 3 stars.'
                          : '${course.title} · lesson ${done + 1} of '
                                '${course.lessons.length}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.play_circle_fill_rounded,
                color: KnightlyColors.gold,
                size: 30,
              ),
            ],
          ),
          if (course != null) ...[
            const SizedBox(height: Space.md),
            KnightlyProgressBar(
              value: done / course.lessons.length,
              color: KnightlyColors.success,
            ),
          ],
        ],
      ),
    );
  }
}
