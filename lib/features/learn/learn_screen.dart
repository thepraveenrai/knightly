import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../data/lesson_progress.dart';
import '../../data/providers.dart';
import '../../learn/lesson_catalog.dart';

class LearnScreen extends ConsumerWidget {
  const LearnScreen({super.key});

  /// Courses planned for later updates, shown as a preview.
  static const upcoming = [
    (CourseLevel.intermediate, 'Tactics: Forks, Pins & Skewers'),
    (CourseLevel.intermediate, 'Opening Principles'),
    (CourseLevel.intermediate, 'Classic Checkmate Patterns'),
    (CourseLevel.advanced, 'Pawn Structures'),
    (CourseLevel.advanced, 'Positional Play & Planning'),
    (CourseLevel.advanced, 'Essential Endgames'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final progress = ref.watch(lessonProgressProvider).value ?? const {};
    final next = ref.watch(nextLessonProvider);
    final total = LessonCatalog.allLessons.length;
    final done = LessonCatalog.allLessons
        .where((l) => progress.containsKey(l.id))
        .length;
    final stars = progress.values.fold<int>(0, (n, r) => n + r.stars);

    return TabPage(
      title: 'Learn',
      subtitle: 'Learn by playing on the board, not by reading.',
      children: [
        KnightlyCard(
          tone: KnightlyCardTone.dark,
          onTap: next == null
              ? null
              : () => context.push(Routes.lesson(next.id)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Eyebrow(
                    next == null ? 'All done' : 'Up next',
                    color: KnightlyColors.gold,
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.star_rounded,
                    color: KnightlyColors.gold,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$stars',
                    style: text.labelLarge?.copyWith(
                      color: KnightlyColors.ivory,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(
                next?.title ?? 'Beginner path complete!',
                style: text.headlineSmall?.copyWith(
                  color: KnightlyColors.ivory,
                ),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                next == null
                    ? 'New courses are on the way. Replay lessons for 3 stars.'
                    : '${LessonCatalog.courseOf(next.id)!.title} · '
                          '${next.summary}',
                style: text.bodyMedium?.copyWith(
                  color: KnightlyColors.ivory.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: Space.md),
              KnightlyProgressBar(
                value: total == 0 ? 0 : done / total,
                track: KnightlyColors.ivory.withValues(alpha: 0.15),
              ),
              const SizedBox(height: Space.xs),
              Text(
                '$done of $total lessons',
                style: text.bodySmall?.copyWith(
                  color: KnightlyColors.ivory.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        _LevelHeader(level: CourseLevel.beginner),
        for (final course in LessonCatalog.courses)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.md),
            child: _CourseCard(course: course, progress: progress),
          ),
        for (final level in [
          CourseLevel.intermediate,
          CourseLevel.advanced,
        ]) ...[
          const SizedBox(height: Space.md),
          _LevelHeader(level: level),
          for (final (l, title) in upcoming)
            if (l == level)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.sm),
                child: KnightlyCard(
                  padding: const EdgeInsets.all(Space.md),
                  child: Row(
                    children: [
                      Expanded(child: Text(title, style: text.titleSmall)),
                      const Tag('Coming soon'),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _LevelHeader extends StatelessWidget {
  const _LevelHeader({required this.level});
  final CourseLevel level;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (level) {
      CourseLevel.beginner => ('Beginner', KnightlyColors.success),
      CourseLevel.intermediate => ('Intermediate', KnightlyColors.gold),
      CourseLevel.advanced => ('Advanced', KnightlyColors.navy),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: Space.xs),
          Text(label, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.progress});

  final Course course;
  final Map<String, LessonResult> progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final done = course.lessons.where((l) => progress.containsKey(l.id)).length;

    return KnightlyCard(
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.md,
        Space.md,
        Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(course.title, style: text.titleMedium),
          const SizedBox(height: 2),
          Text(course.summary, style: text.bodySmall),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              Expanded(
                child: KnightlyProgressBar(
                  value: done / course.lessons.length,
                  color: KnightlyColors.success,
                ),
              ),
              const SizedBox(width: Space.sm),
              Text('$done/${course.lessons.length}', style: text.labelMedium),
            ],
          ),
          const SizedBox(height: Space.xs),
          for (final (i, lesson) in course.lessons.indexed)
            _LessonRow(
              lesson: lesson,
              result: progress[lesson.id],
              // Lessons unlock in order within a course.
              locked: i > 0 && !progress.containsKey(course.lessons[i - 1].id),
              isNext:
                  !progress.containsKey(lesson.id) &&
                  (i == 0 || progress.containsKey(course.lessons[i - 1].id)),
            ),
        ],
      ),
    );
  }
}

class _LessonRow extends StatelessWidget {
  const _LessonRow({
    required this.lesson,
    required this.result,
    required this.locked,
    required this.isNext,
  });

  final Lesson lesson;
  final LessonResult? result;
  final bool locked;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = result;
    final Widget trailing;
    if (r != null) {
      trailing = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              Icons.star_rounded,
              size: 18,
              color: i < r.stars ? KnightlyColors.gold : KnightlyColors.outline,
            ),
        ],
      );
    } else if (locked) {
      trailing = const Icon(
        Icons.lock_outline_rounded,
        size: 18,
        color: KnightlyColors.inkFaint,
      );
    } else {
      trailing = const Icon(
        Icons.play_circle_fill_rounded,
        size: 26,
        color: KnightlyColors.gold,
      );
    }

    return InkWell(
      key: ValueKey('lesson-row-${lesson.id}'),
      borderRadius: Radii.tile,
      onTap: locked ? null : () => context.push(Routes.lesson(lesson.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.sm),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    style: text.titleSmall?.copyWith(
                      color: locked ? KnightlyColors.inkFaint : null,
                    ),
                  ),
                  Text(lesson.summary, style: text.bodySmall),
                ],
              ),
            ),
            if (isNext && !locked) ...[
              const Tag.gold('Next'),
              const SizedBox(width: Space.xs),
            ],
            trailing,
          ],
        ),
      ),
    );
  }
}
