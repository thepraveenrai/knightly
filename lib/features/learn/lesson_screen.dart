import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../chessboard/chessboard.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../data/settings.dart';
import '../../learn/lesson_catalog.dart';
import '../../learn/lesson_session.dart';
import '../shared/app_board.dart';
import 'lesson_controller.dart';

/// Plays an interactive lesson step by step.
class LessonScreen extends ConsumerStatefulWidget {
  const LessonScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends ConsumerState<LessonScreen> {
  bool _showComplete = false;

  static const _gold = Color(0x55C8A96B);
  static const _green = Color(0x804C9B75);
  static const _red = Color(0x88D0584E);

  @override
  Widget build(BuildContext context) {
    final provider = lessonControllerProvider(widget.lessonId);
    final state = ref.watch(provider);
    final c = ref.read(provider.notifier);
    final s = state.session;
    final course = LessonCatalog.courseOf(widget.lessonId);
    final pieces = ref.watch(boardSettingsProvider).pieceSet;

    if (_showComplete) {
      return _LessonComplete(
        session: s,
        onRetry: () {
          c.restart();
          setState(() => _showComplete = false);
        },
      );
    }

    final step = s.step;
    final last = s.game.lastMove;
    final hint = s.showHint ? s.hintMove : null;
    final highlights = <Square, Color>{
      for (final h in step.highlights) Square.fromName(h): _gold,
      for (final f in s.found) f: _green,
      if (s.lastWrongSquare != null) s.lastWrongSquare!: _red,
    };

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close lesson',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.pop(),
        ),
        title: Column(
          children: [
            if (course != null)
              Text(
                course.title.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: KnightlyColors.goldDeep),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            Text(s.lesson.title),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(10),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.gutter,
              0,
              Space.gutter,
              Space.xs,
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: s.progress),
              duration: Motion.slow,
              curve: Motion.curve,
              builder: (_, v, _) =>
                  KnightlyProgressBar(value: v, color: KnightlyColors.success),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(6, Space.sm, 6, Space.md),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Stack(
                        children: [
                          AppBoard(
                            key: const ValueKey('lesson-board'),
                            orientation: s.playerSide,
                            position: s.game.position,
                            interactiveSide: s.movableSide,
                            selected: state.selected,
                            legalTargets: state.legalTargets,
                            lastMove: last == null
                                ? null
                                : (from: last.from, to: last.to),
                            checkSquare: s.game.checkedKingSquare,
                            highlights: highlights,
                            arrows: [
                              if (!s.solved)
                                for (final (f, t) in step.arrows)
                                  BoardArrow(
                                    Square.fromName(f),
                                    Square.fromName(t),
                                  ),
                              if (step is ExplainStep)
                                for (final (f, t) in step.arrows)
                                  BoardArrow(
                                    Square.fromName(f),
                                    Square.fromName(t),
                                  ),
                              if (hint != null) BoardArrow(hint.$1, hint.$2),
                            ],
                            onSquareTap: c.tapSquare,
                            onDragStart: c.select,
                            onDrop: c.dropPiece,
                          ),
                          if (state.pendingPromotion != null)
                            Positioned.fill(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: PromotionPicker(
                                  side: s.game.turn,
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
                    child: AnimatedSwitcher(
                      duration: Motion.medium,
                      child: _InstructionCard(
                        key: ValueKey(s.stepIndex),
                        session: s,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _BottomBar(
              session: s,
              onHint: c.showHint,
              onContinue: () {
                if (s.isFinished) {
                  setState(() => _showComplete = true);
                } else {
                  c.next();
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InstructionCard extends StatelessWidget {
  const _InstructionCard({super.key, required this.session});

  final LessonSession session;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = session;
    final eyebrow = switch (s.step) {
      ExplainStep() => 'Learn',
      SquareQuizStep() => 'Find the squares',
      MoveStep() => 'Your move',
    };
    final feedbackColor = switch (s.feedback) {
      LessonFeedback.correct => KnightlyColors.success,
      LessonFeedback.wrong => KnightlyColors.danger,
      LessonFeedback.none => KnightlyColors.slate,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Eyebrow(eyebrow),
        const SizedBox(height: Space.xxs),
        Text(s.instruction, style: text.titleMedium?.copyWith(height: 1.45)),
        AnimatedSize(
          duration: Motion.medium,
          curve: Motion.curve,
          child: s.message == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: Space.sm),
                  child: AnimatedContainer(
                    duration: Motion.fast,
                    key: const ValueKey('lesson-feedback'),
                    padding: const EdgeInsets.all(Space.sm),
                    decoration: BoxDecoration(
                      color: feedbackColor.withValues(alpha: 0.1),
                      borderRadius: Radii.tile,
                      border: Border.all(
                        color: feedbackColor.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          switch (s.feedback) {
                            LessonFeedback.correct =>
                              Icons.check_circle_rounded,
                            LessonFeedback.wrong => Icons.close_rounded,
                            LessonFeedback.none => Icons.info_outline_rounded,
                          },
                          color: feedbackColor,
                          size: 20,
                        ),
                        const SizedBox(width: Space.xs),
                        Expanded(
                          child: Text(
                            s.message!,
                            style: text.bodyMedium?.copyWith(
                              color: KnightlyColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        if (s.showHint &&
            s.step is MoveStep &&
            (s.step as MoveStep).hint != null)
          Padding(
            padding: const EdgeInsets.only(top: Space.sm),
            child: Row(
              children: [
                const Icon(
                  Icons.lightbulb_rounded,
                  color: KnightlyColors.success,
                  size: 18,
                ),
                const SizedBox(width: Space.xs),
                Expanded(
                  child: Text(
                    (s.step as MoveStep).hint!,
                    style: text.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.session,
    required this.onHint,
    required this.onContinue,
  });

  final LessonSession session;
  final VoidCallback onHint;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final canHint = s.step is MoveStep && !s.solved && !s.showHint;
    final ready = s.solved && s.pendingReply == null;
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
        child: Row(
          children: [
            if (s.step is MoveStep) ...[
              OutlinedButton.icon(
                key: const ValueKey('lesson-hint'),
                onPressed: canHint ? onHint : null,
                icon: const Icon(Icons.lightbulb_outline_rounded),
                label: const Text('Hint'),
              ),
              const SizedBox(width: Space.sm),
            ],
            Expanded(
              child: FilledButton(
                key: const ValueKey('lesson-continue'),
                onPressed: ready ? onContinue : null,
                style: FilledButton.styleFrom(
                  backgroundColor: s.feedback == LessonFeedback.correct
                      ? KnightlyColors.success
                      : KnightlyColors.navy,
                ),
                child: Text(s.isLastStep && ready ? 'Finish' : 'Continue'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonComplete extends StatelessWidget {
  const _LessonComplete({required this.session, required this.onRetry});

  final LessonSession session;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = session;
    final next = LessonCatalog.nextInCourse(s.lesson.id);
    final remark = switch (s.stars) {
      3 => 'Flawless — no mistakes, no hints.',
      2 => 'Nicely done. Replay for a perfect score.',
      _ => 'Lesson complete. Practice makes perfect!',
    };

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Space.lg),
          child: Column(
            children: [
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < 3; i++)
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 380 + i * 160),
                      curve: Curves.easeOutBack,
                      builder: (_, v, child) =>
                          Transform.scale(scale: v, child: child),
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 4,
                          right: 4,
                          bottom: i == 1 ? 18 : 0,
                        ),
                        child: Icon(
                          Icons.star_rounded,
                          size: i == 1 ? 76 : 60,
                          color: i < s.stars
                              ? KnightlyColors.gold
                              : KnightlyColors.outline,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.lg),
              const Eyebrow('Lesson complete'),
              const SizedBox(height: Space.xs),
              Text(
                s.lesson.title,
                style: text.displaySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: Space.xs),
              Text(remark, style: text.bodyLarge, textAlign: TextAlign.center),
              const Spacer(),
              if (next != null)
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const ValueKey('lesson-next'),
                    onPressed: () =>
                        context.pushReplacement(Routes.lesson(next.id)),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    label: Text('Next: ${next.title}'),
                  ),
                ),
              const SizedBox(height: Space.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onRetry,
                      child: const Text('Practice again'),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('lesson-done'),
                      onPressed: () => context.pop(),
                      child: const Text('Back to lessons'),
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
