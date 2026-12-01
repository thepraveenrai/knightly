import 'package:material_ui/material_ui.dart';

import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';

class LearnScreen extends StatelessWidget {
  const LearnScreen({super.key});

  static const paths = [
    (
      level: 'Beginner',
      color: KnightlyColors.success,
      courses: [
        ('The Pieces & How They Move', 6),
        ('Special Moves: Castling, En Passant, Promotion', 4),
        ('Check, Checkmate & Stalemate', 5),
        ('Your First Checkmates', 6),
      ],
    ),
    (
      level: 'Intermediate',
      color: KnightlyColors.gold,
      courses: [
        ('Tactics: Forks, Pins & Skewers', 8),
        ('Opening Principles', 5),
        ('Popular Openings', 8),
        ('Classic Checkmate Patterns', 7),
      ],
    ),
    (
      level: 'Advanced',
      color: KnightlyColors.navy,
      courses: [
        ('Pawn Structures', 6),
        ('Positional Play & Planning', 8),
        ('Essential Endgames', 9),
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TabPage(
      title: 'Learn',
      subtitle: 'Learn by playing on the board, not by reading.',
      children: [
        KnightlyCard(
          tone: KnightlyCardTone.dark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Tag.onDark('Coming soon', icon: Icons.auto_awesome),
              const SizedBox(height: Space.sm),
              Text(
                'Interactive lessons',
                style: text.headlineSmall?.copyWith(
                  color: KnightlyColors.ivory,
                ),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                'Every lesson is played on a real board, with guided moves and '
                'an explanation of why each idea works.',
                style: text.bodyMedium?.copyWith(
                  color: KnightlyColors.ivory.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
        for (final path in paths) ...[
          const SizedBox(height: Space.xl),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: path.color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: Space.xs),
              Text(path.level, style: text.titleLarge),
            ],
          ),
          const SizedBox(height: Space.sm),
          for (final (title, lessons) in path.courses)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: KnightlyCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: Space.md,
                  vertical: Space.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: text.titleSmall),
                          const SizedBox(height: 2),
                          Text('$lessons lessons', style: text.bodySmall),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.lock_outline_rounded,
                      size: 18,
                      color: KnightlyColors.inkFaint,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
