import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';

class PlayScreen extends StatelessWidget {
  const PlayScreen({super.key});

  /// The planned bot ladder (implemented in Phase 2).
  static const bots = [
    (name: 'Pip', level: 'Beginner', rating: 400),
    (name: 'Rook-ie', level: 'Casual', rating: 800),
    (name: 'Bishop Ada', level: 'Club', rating: 1200),
    (name: 'Sir Gambit', level: 'Advanced', rating: 1600),
    (name: 'The Duchess', level: 'Expert', rating: 2000),
    (name: 'Knightfall', level: 'Master', rating: 2400),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TabPage(
      title: 'Play',
      subtitle: 'Choose how you want to play.',
      children: [
        _ModeCard(
          icon: Icons.people_alt_outlined,
          title: 'Pass & Play',
          description:
              'Two players on one device. Fully offline, with undo and a '
              'board that can rotate between turns.',
          action: FilledButton(
            key: const ValueKey('start-pass-and-play'),
            onPressed: () => context.push(Routes.localGame),
            child: const Text('Start game'),
          ),
        ),
        const SizedBox(height: Space.md),
        _ModeCard(
          icon: Icons.memory_rounded,
          title: 'Play the Computer',
          description:
              'Six bots from first-steps friendly to master strength — all '
              'running on your device.',
          tag: const Tag.gold('Coming soon'),
          action: null,
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Meet the bots'),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: bots.length,
            separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
            itemBuilder: (context, i) {
              final bot = bots[i];
              return SizedBox(
                width: 116,
                child: KnightlyCard(
                  padding: const EdgeInsets.all(Space.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _botTints[i % _botTints.length],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          bot.name.characters.first,
                          style: text.titleMedium?.copyWith(
                            color: i < 2
                                ? KnightlyColors.navy
                                : KnightlyColors.ivory,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        bot.name,
                        style: text.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${bot.level} · ${bot.rating}',
                        style: text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Bot avatar tints, light to dark as strength rises.
const _botTints = [
  KnightlyColors.goldSoft,
  KnightlyColors.gold,
  KnightlyColors.success,
  KnightlyColors.slate,
  KnightlyColors.navySoft,
  KnightlyColors.navy,
];

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
    this.tag,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget? action;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return KnightlyCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: icon),
              const SizedBox(width: Space.md),
              Expanded(child: Text(title, style: text.titleLarge)),
              ?tag,
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(description, style: text.bodyMedium),
          if (action != null) ...[
            const SizedBox(height: Space.md),
            SizedBox(width: double.infinity, child: action),
          ],
        ],
      ),
    );
  }
}
