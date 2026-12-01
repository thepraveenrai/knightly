import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../analysis/game_analysis.dart';
import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../chessboard/chessboard.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../data/saved_game.dart';
import '../puzzles/puzzle_screen.dart' show nextPuzzleId;
import '../shared/app_board.dart';
import 'eval_graph.dart';
import 'review_controller.dart';

Color classColor(MoveClass c) => switch (c) {
  MoveClass.great => const Color(0xFF3C86C4),
  MoveClass.best => KnightlyColors.success,
  MoveClass.excellent => const Color(0xFF6DAE8B),
  MoveClass.good => KnightlyColors.slate,
  MoveClass.inaccuracy => KnightlyColors.warning,
  MoveClass.mistake || MoveClass.missedWin => const Color(0xFFDB7A3A),
  MoveClass.blunder => KnightlyColors.danger,
};

/// Move-by-move review of a finished (or in-progress) game.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = reviewControllerProvider(gameId);
    final s = ref.watch(provider);
    final c = ref.read(provider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Game review'),
        actions: [
          if (s.saved != null)
            IconButton(
              tooltip: 'Copy PGN',
              icon: const Icon(Icons.copy_all_rounded),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _pgn(s.saved!)));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('PGN copied to clipboard')),
                );
              },
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: switch (s) {
          ReviewState(:final error?) => _ErrorView(
            message: error,
            onRetry: s.game == null || s.game!.moves.isEmpty
                ? null
                : c.retryLoad,
          ),
          ReviewState(analysis: null) => _Analysing(state: s),
          _ => _Loaded(state: s, controller: c),
        },
      ),
    );
  }

  static String _pgn(SavedGame g) {
    final bot = g.bot;
    String name(Side side) => bot == null
        ? (side == Side.white ? 'White' : 'Black')
        : side == g.playerSide
        ? 'You'
        : bot.name;
    return g.toGame().toPgn(
      white: name(Side.white),
      black: name(Side.black),
      date: g.createdAt,
    );
  }
}

String _sideName(SavedGame? g, Side side) {
  final bot = g?.bot;
  if (g == null || bot == null) return side == Side.white ? 'White' : 'Black';
  return side == g.playerSide ? 'You' : bot.name;
}

class _Analysing extends StatelessWidget {
  const _Analysing({required this.state});
  final ReviewState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final g = state.game;
    return ListView(
      padding: const EdgeInsets.all(Space.gutter),
      children: [
        if (g != null)
          IgnorePointer(
            child: AppBoard(
              position: g
                  .truncate(state.done.clamp(0, g.moves.length))
                  .position,
              animate: false,
            ),
          ),
        const SizedBox(height: Space.lg),
        const Eyebrow('Analysing'),
        const SizedBox(height: Space.xs),
        Text('Stockfish is reviewing your game', style: text.titleLarge),
        const SizedBox(height: Space.sm),
        TweenAnimationBuilder<double>(
          tween: Tween(end: state.progress),
          duration: Motion.medium,
          builder: (_, v, _) => KnightlyProgressBar(
            value: v,
            color: KnightlyColors.gold,
            height: 8,
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          state.total == 0
              ? 'Preparing…'
              : 'Position ${state.done} of ${state.total} · runs fully on your device',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 40,
              color: KnightlyColors.inkFaint,
            ),
            const SizedBox(height: Space.sm),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: Space.md),
              FilledButton(onPressed: onRetry, child: const Text('Try again')),
            ],
          ],
        ),
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({required this.state, required this.controller});

  final ReviewState state;
  final ReviewController controller;

  @override
  Widget build(BuildContext context) {
    final a = state.analysis!;
    final s = state;
    final c = controller;
    final board = s.boardGame!;
    final current = s.current;
    final retry = c.retryTarget;
    final last = board.lastMove;

    // Arrow for the better move (drawn from the position before the move).
    final arrows = <BoardArrow>[
      if (!s.retrying && current != null && current.bestUci != null)
        BoardArrow(
          Square.fromName(current.bestUci!.substring(0, 2)),
          Square.fromName(current.bestUci!.substring(2, 4)),
          color: const Color(0xCC4C9B75),
        ),
      if (s.retrying &&
          s.retryResult == RetryResult.wrong &&
          retry?.bestUci != null)
        BoardArrow(
          Square.fromName(retry!.bestUci!.substring(0, 2)),
          Square.fromName(retry.bestUci!.substring(2, 4)),
          color: const Color(0xCC4C9B75),
        ),
    ];

    final orientation = s.saved?.playerSide ?? Side.white;
    final markers = <int, Color>{
      for (final m in a.moves)
        if (m.cls.isError || m.cls == MoveClass.great)
          m.ply + 1: classColor(m.cls),
    };

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.gutter,
              Space.xs,
              Space.gutter,
              Space.md,
            ),
            children: [
              _Summary(analysis: a, saved: s.saved),
              const SizedBox(height: Space.md),
              EvalGraph(
                key: const ValueKey('eval-graph'),
                series: a.whiteWinSeries,
                cursor: s.cursor,
                markers: markers,
                onSeek: c.goTo,
              ),
              const SizedBox(height: Space.md),
              AppBoard(
                key: const ValueKey('review-board'),
                position: board.position,
                orientation: orientation,
                lastMove: s.retrying || last == null
                    ? null
                    : (from: last.from, to: last.to),
                checkSquare: board.checkedKingSquare,
                arrows: arrows,
                interactiveSide: s.retrying && s.retryResult == RetryResult.none
                    ? board.turn
                    : null,
                selected: s.retrySelected,
                legalTargets: s.retrySelected == null
                    ? const {}
                    : board.legalDestinationsFrom(s.retrySelected!),
                onSquareTap: s.retrying ? c.retryTap : null,
                onDrop: s.retrying ? c.retryDrop : null,
              ),
              const SizedBox(height: Space.md),
              if (s.retrying && retry != null)
                _RetryCard(state: s, target: retry, onDone: c.endRetry)
              else
                _MoveCard(
                  move: current,
                  onRetry: current != null && current.cls.isError
                      ? c.startRetry
                      : null,
                ),
              const SizedBox(height: Space.md),
              _MoveStrip(analysis: a, cursor: s.cursor, onSelect: c.goTo),
              if (a.keyMoments.isNotEmpty) ...[
                const SizedBox(height: Space.lg),
                const SectionHeader(title: 'Key moments'),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    for (final m in a.keyMoments)
                      ActionChip(
                        avatar: Icon(
                          Icons.circle,
                          size: 10,
                          color: classColor(m.cls),
                        ),
                        label: Text('${_moveLabel(m)} · ${m.cls.label}'),
                        onPressed: () => c.goTo(m.ply + 1),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: Space.lg),
              const SectionHeader(title: 'What to practise'),
              for (final r in a.recommendations(
                side: s.saved?.mode == GameMode.computer
                    ? s.saved?.playerSide
                    : null,
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: _RecommendationCard(rec: r),
                ),
            ],
          ),
        ),
        _NavBar(
          cursor: s.cursor,
          max: a.moves.length,
          onFirst: c.first,
          onPrev: c.previous,
          onNext: c.next,
          onLast: c.last,
        ),
      ],
    );
  }
}

String _moveLabel(MoveAnalysis m) {
  final n = m.record.moveNumber;
  final dots = m.side == Side.white ? '.' : '…';
  return '$n$dots ${m.record.san}${m.cls.symbol == '★' ? '' : m.cls.symbol}';
}

class _Summary extends StatelessWidget {
  const _Summary({required this.analysis, required this.saved});
  final GameAnalysis analysis;
  final SavedGame? saved;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    Widget column(Side side) {
      final acc = analysis.accuracy(side);
      return Expanded(
        child: Column(
          children: [
            Text(_sideName(saved, side), style: text.titleSmall),
            const SizedBox(height: Space.xxs),
            Text(
              acc == null ? '—' : '${acc.round()}%',
              style: text.displaySmall,
            ),
            Text('accuracy', style: text.bodySmall),
            const SizedBox(height: Space.sm),
            for (final cls in const [
              MoveClass.great,
              MoveClass.best,
              MoveClass.inaccuracy,
              MoveClass.mistake,
              MoveClass.blunder,
            ])
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.circle, size: 8, color: classColor(cls)),
                    const SizedBox(width: 6),
                    Text(
                      '${analysis.count(side, cls) + (cls == MoveClass.mistake ? analysis.count(side, MoveClass.missedWin) : 0)} ${cls.label.toLowerCase()}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return KnightlyCard(
      key: const ValueKey('review-summary'),
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Row(
        children: [
          column(Side.white),
          Container(width: 1, height: 150, color: KnightlyColors.outline),
          column(Side.black),
        ],
      ),
    );
  }
}

class _MoveCard extends StatelessWidget {
  const _MoveCard({required this.move, this.onRetry});
  final MoveAnalysis? move;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final m = move;
    if (m == null) {
      return KnightlyCard(
        child: Text(
          'Starting position. Step through the game with the arrows below, '
          'or tap the graph.',
          style: text.bodyMedium,
        ),
      );
    }
    final color = classColor(m.cls);
    return KnightlyCard(
      key: const ValueKey('move-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: Radii.chip,
                ),
                child: Text(
                  m.cls.label,
                  style: text.labelMedium?.copyWith(color: color),
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(child: Text(_moveLabel(m), style: text.titleMedium)),
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(m.explanation, style: text.bodyMedium?.copyWith(height: 1.5)),
          if (onRetry != null) ...[
            const SizedBox(height: Space.md),
            OutlinedButton.icon(
              key: const ValueKey('review-retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.psychology_alt_outlined),
              label: const Text('Find a better move'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RetryCard extends StatelessWidget {
  const _RetryCard({
    required this.state,
    required this.target,
    required this.onDone,
  });

  final ReviewState state;
  final MoveAnalysis target;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (color, message) = switch (state.retryResult) {
      RetryResult.none => (
        KnightlyColors.slate,
        'In the game you played ${target.record.san}. Find a better move.',
      ),
      RetryResult.correct => (
        KnightlyColors.success,
        'Yes! ${target.bestSan ?? 'That'} is the engine\'s choice.',
      ),
      RetryResult.wrong => (
        KnightlyColors.danger,
        'Not quite. The best move was ${target.bestSan ?? '—'} (shown in green).',
      ),
    };
    return KnightlyCard(
      key: const ValueKey('retry-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Practice'),
          const SizedBox(height: Space.xs),
          Text(message, style: text.titleMedium?.copyWith(color: color)),
          if (state.retryResult != RetryResult.none) ...[
            const SizedBox(height: Space.md),
            FilledButton(
              onPressed: onDone,
              child: const Text('Continue review'),
            ),
          ],
        ],
      ),
    );
  }
}

class _MoveStrip extends StatefulWidget {
  const _MoveStrip({
    required this.analysis,
    required this.cursor,
    required this.onSelect,
  });

  final GameAnalysis analysis;
  final int cursor;
  final ValueChanged<int> onSelect;

  @override
  State<_MoveStrip> createState() => _MoveStripState();
}

class _MoveStripState extends State<_MoveStrip> {
  final _scroll = ScrollController();
  static const _chipWidth = 78.0;

  @override
  void didUpdateWidget(_MoveStrip old) {
    super.didUpdateWidget(old);
    if (old.cursor != widget.cursor && _scroll.hasClients) {
      final target = (widget.cursor - 2) * _chipWidth;
      _scroll.animateTo(
        target.clamp(0, _scroll.position.maxScrollExtent),
        duration: Motion.medium,
        curve: Motion.curve,
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final moves = widget.analysis.moves;
    return SizedBox(
      height: 40,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        itemCount: moves.length,
        itemExtent: _chipWidth,
        itemBuilder: (context, i) {
          final m = moves[i];
          final active = widget.cursor == i + 1;
          final color = classColor(m.cls);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => widget.onSelect(i + 1),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? KnightlyColors.navy : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: m.cls.isError || m.cls == MoveClass.great
                        ? color
                        : KnightlyColors.outline,
                  ),
                ),
                child: Text(
                  _moveLabel(m),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  style: text.labelMedium?.copyWith(
                    color: active ? KnightlyColors.ivory : KnightlyColors.ink,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RecommendationCard extends ConsumerWidget {
  const _RecommendationCard({required this.rec});
  final Recommendation rec;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final theme = rec.puzzleTheme;
    return KnightlyCard(
      onTap: theme != null
          ? () => context.push(
              Routes.puzzle(nextPuzzleId(ref, theme.name), set: theme.name),
            )
          : rec.opensLearn
          ? () => context.go(Routes.learn)
          : null,
      child: Row(
        children: [
          const IconBadge(
            icon: Icons.trending_up_rounded,
            background: Color(0x264C9B75),
            foreground: KnightlyColors.success,
          ),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rec.title, style: text.titleSmall),
                const SizedBox(height: 2),
                Text(rec.body, style: text.bodySmall),
              ],
            ),
          ),
          if (theme != null || rec.opensLearn)
            const Icon(
              Icons.chevron_right_rounded,
              color: KnightlyColors.inkFaint,
            ),
        ],
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({
    required this.cursor,
    required this.max,
    required this.onFirst,
    required this.onPrev,
    required this.onNext,
    required this.onLast,
  });

  final int cursor;
  final int max;
  final VoidCallback onFirst;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onLast;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String tip, VoidCallback? onTap, Key key) =>
        Expanded(
          child: IconButton(
            key: key,
            tooltip: tip,
            onPressed: onTap,
            iconSize: 28,
            icon: Icon(icon),
          ),
        );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: KnightlyColors.surface,
        border: Border(top: BorderSide(color: KnightlyColors.outline)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.xxs),
        child: Row(
          children: [
            btn(
              Icons.first_page_rounded,
              'Start',
              cursor > 0 ? onFirst : null,
              const ValueKey('nav-first'),
            ),
            btn(
              Icons.chevron_left_rounded,
              'Previous',
              cursor > 0 ? onPrev : null,
              const ValueKey('nav-prev'),
            ),
            btn(
              Icons.chevron_right_rounded,
              'Next',
              cursor < max ? onNext : null,
              const ValueKey('nav-next'),
            ),
            btn(
              Icons.last_page_rounded,
              'End',
              cursor < max ? onLast : null,
              const ValueKey('nav-last'),
            ),
          ],
        ),
      ),
    );
  }
}
