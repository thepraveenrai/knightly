import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../chessboard/chessboard.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../data/puzzle_progress.dart';
import '../../data/settings.dart';
import '../../puzzles/puzzle.dart';
import '../../puzzles/puzzle_pack.dart';
import '../../puzzles/puzzle_session.dart';
import '../shared/app_board.dart';
import 'puzzle_controller.dart';

/// Which collection a puzzle was opened from ("daily", "mix" or a theme).
typedef PuzzleSet = String;

/// Puzzles opened in this app run, so "Next" never loops back to one just
/// played even before saved progress has loaded or caught up.
final _shownThisRun = <String>{};

/// Picks the next puzzle in [set] after [current].
String nextPuzzleId(WidgetRef ref, PuzzleSet set, {String? current}) {
  final (stats, records) =
      ref.read(puzzleProgressProvider).value ??
      (const PuzzleStats(), const <String, PuzzleRecord>{});
  final theme = PuzzleTheme.values.where((t) => t.name == set).firstOrNull;
  if (current != null) _shownThisRun.add(current);
  return PuzzlePack.next(
    theme: theme,
    attempted: {...records.keys, ..._shownThisRun},
    solved: {
      for (final e in records.entries)
        if (e.value.solved) e.key,
    },
    rating: stats.rating,
    excluding: current,
  ).id;
}

class PuzzleScreen extends ConsumerWidget {
  const PuzzleScreen({super.key, required this.puzzleId, required this.set});

  final String puzzleId;
  final PuzzleSet set;

  String get _title => switch (set) {
    'daily' => 'Daily Puzzle',
    'mix' => 'Puzzle Practice',
    _ =>
      PuzzleTheme.values.where((t) => t.name == set).firstOrNull?.title ??
          'Puzzle',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    _shownThisRun.add(puzzleId);
    // Keep saved progress loaded and current, for picking the next puzzle.
    ref.watch(puzzleProgressProvider);
    final provider = puzzleControllerProvider(puzzleId);
    final state = ref.watch(provider);
    final c = ref.read(provider.notifier);
    final s = state.session;
    final text = Theme.of(context).textTheme;
    final pieces = ref.watch(boardSettingsProvider).pieceSet;
    final last = s.game.lastMove;
    final hintSq = s.hintShown ? s.hintSquare : null;

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(6, Space.xs, 6, Space.md),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                    child: _Header(session: s),
                  ),
                  const SizedBox(height: Space.sm),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Stack(
                        children: [
                          AppBoard(
                            key: const ValueKey('puzzle-board'),
                            position: s.game.position,
                            orientation: s.playerSide,
                            interactiveSide: s.canMove ? s.playerSide : null,
                            selected: state.selected,
                            legalTargets: state.legalTargets,
                            lastMove: last == null
                                ? null
                                : (from: last.from, to: last.to),
                            checkSquare: s.game.checkedKingSquare,
                            highlights: {?hintSq: const Color(0x994C9B75)},
                            onSquareTap: c.tapSquare,
                            onDragStart: c.select,
                            onDrop: c.dropPiece,
                          ),
                          if (state.pendingPromotion != null)
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: PromotionPicker(
                                  side: s.playerSide,
                                  pieceSet: pieces,
                                  onSelected: c.completePromotion,
                                  onCancel: c.cancelPromotion,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                    child: _Feedback(state: state),
                  ),
                  if (s.hintShown) ...[
                    const SizedBox(height: Space.xs),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.sm),
                      child: Text(
                        'Hint: move the highlighted piece.',
                        style: text.bodyMedium,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _Actions(
              session: s,
              onHint: c.hint,
              onSolution: c.giveUp,
              onRetry: c.retry,
              onNext: () => context.pushReplacement(
                Routes.puzzle(
                  nextPuzzleId(
                    ref,
                    set == 'daily' ? 'mix' : set,
                    current: puzzleId,
                  ),
                  set: set == 'daily' ? 'mix' : set,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.session});
  final PuzzleSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = session;
    final side = s.playerSide == Side.white ? 'White' : 'Black';
    return Row(
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: s.playerSide == Side.white
                ? KnightlyColors.surface
                : KnightlyColors.navy,
            shape: BoxShape.circle,
            border: Border.all(color: KnightlyColors.navy, width: 1.5),
          ),
        ),
        const SizedBox(width: Space.xs),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$side to move', style: text.titleMedium),
              Text(s.puzzle.goal, style: text.bodySmall),
            ],
          ),
        ),
        Tag(s.puzzle.theme.title),
        const SizedBox(width: Space.xs),
        Tag.gold('${s.puzzle.rating}', icon: Icons.bar_chart_rounded),
      ],
    );
  }
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.state});
  final PuzzleViewState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = state.session;
    final delta = state.ratingDelta;
    final deltaText = delta == null
        ? ''
        : '  ·  rating ${delta >= 0 ? '+' : ''}$delta';

    final (icon, color, message) = switch ((s.state, s.feedback)) {
      (PuzzleState.solved, _) => (
        Icons.emoji_events_rounded,
        KnightlyColors.success,
        s.cleanSolve ? 'Solved!$deltaText' : 'Solved — well found.$deltaText',
      ),
      (PuzzleState.revealed, _) => (
        Icons.visibility_outlined,
        KnightlyColors.slate,
        'Here is the solution.$deltaText Study it and try the next one.',
      ),
      (_, PuzzleFeedback.correct) => (
        Icons.check_circle_rounded,
        KnightlyColors.success,
        'Best move! Keep going…',
      ),
      (_, PuzzleFeedback.wrong) => (
        Icons.close_rounded,
        KnightlyColors.danger,
        "That's not it. Try again.$deltaText",
      ),
      _ => (
        Icons.psychology_alt_outlined,
        KnightlyColors.slate,
        'Your turn. Look for checks, captures and threats.',
      ),
    };

    return AnimatedContainer(
      duration: Motion.fast,
      key: const ValueKey('puzzle-feedback'),
      padding: const EdgeInsets.all(Space.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: Radii.tile,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              message,
              style: text.bodyMedium?.copyWith(color: KnightlyColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.session,
    required this.onHint,
    required this.onSolution,
    required this.onRetry,
    required this.onNext,
  });

  final PuzzleSession session;
  final VoidCallback onHint;
  final VoidCallback onSolution;
  final VoidCallback onRetry;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final s = session;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: KnightlyColors.surface,
        border: Border(top: BorderSide(color: KnightlyColors.outline)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Space.gutter,
          Space.sm,
          Space.gutter,
          Space.sm,
        ),
        child: s.isOver
            ? Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Retry'),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('puzzle-next'),
                      onPressed: onNext,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Next puzzle'),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('puzzle-hint'),
                      onPressed: s.canMove && !s.hintShown ? onHint : null,
                      icon: const Icon(Icons.lightbulb_outline_rounded),
                      label: const Text('Hint'),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('puzzle-solution'),
                      onPressed: onSolution,
                      icon: const Icon(Icons.visibility_outlined),
                      label: const Text('Solution'),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
