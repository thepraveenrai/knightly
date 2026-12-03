import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../data/settings.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../home/continue_game_card.dart';
import 'bot_avatar.dart';

class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return TabPage(
      title: 'Play',
      subtitle: 'Choose how you want to play.',
      children: [
        const ContinueGameCard(bottomSpacing: Space.md),
        _ModeCard(
          icon: Icons.memory_rounded,
          title: 'Play the Computer',
          description:
              'Ten bots from first-steps friendly to master strength, plus '
              'a custom bot at any rating. Hints explain the best move. '
              'Fully offline.',
          action: FilledButton(
            key: const ValueKey('open-computer-setup'),
            onPressed: () => context.push(Routes.computerSetup),
            child: const Text('Choose opponent'),
          ),
        ),
        const SizedBox(height: Space.md),
        _ModeCard(
          icon: Icons.people_alt_outlined,
          title: 'Pass & Play',
          description:
              'Two players on one device, with undo and a board that can '
              'rotate between turns.',
          action: OutlinedButton(
            key: const ValueKey('start-pass-and-play'),
            onPressed: () => context.push(Routes.localGame),
            child: const Text('Start game'),
          ),
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Meet the bots'),
        SizedBox(
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: Bots.all.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
            itemBuilder: (context, i) {
              // The ladder, then Knightly Engine at the player's chosen rating.
              final custom = i == Bots.all.length;
              final bot = custom
                  ? Bots.custom(ref.watch(customBotRatingProvider))
                  : Bots.all[i];
              return SizedBox(
                width: 116,
                child: KnightlyCard(
                  padding: const EdgeInsets.all(Space.sm),
                  key: ValueKey('meet-${bot.id}'),
                  onTap: () => context.push(Routes.computerSetupFor(bot.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BotAvatar(bot: bot, size: 36),
                      const Spacer(),
                      Text(
                        bot.name,
                        style: text.titleSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Level and rating on separate lines, so long levels
                      // ("Intermediate") never hide the rating.
                      Text(
                        bot.level,
                        style: text.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${bot.rating}',
                        key: ValueKey('meet-rating-${bot.id}'),
                        style: text.labelMedium,
                        maxLines: 1,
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String description;
  final Widget action;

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
            ],
          ),
          const SizedBox(height: Space.sm),
          Text(description, style: text.bodyMedium),
          const SizedBox(height: Space.md),
          SizedBox(width: double.infinity, child: action),
        ],
      ),
    );
  }
}
