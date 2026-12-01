import 'package:material_ui/material_ui.dart';

import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';

class PuzzlesScreen extends StatelessWidget {
  const PuzzlesScreen({super.key});

  static const categories = [
    (Icons.flag_outlined, 'Mate in 1', 'Find the finishing blow'),
    (Icons.outlined_flag_rounded, 'Mate in 2', 'Plan two moves ahead'),
    (Icons.call_split_rounded, 'Forks', 'Attack two pieces at once'),
    (Icons.push_pin_outlined, 'Pins & Skewers', 'Exploit lined-up pieces'),
    (Icons.bolt_outlined, 'Tactics Mix', 'Progressive difficulty'),
    (Icons.hourglass_bottom_rounded, 'Endgames', 'Convert your advantage'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TabPage(
      title: 'Puzzles',
      subtitle: 'Sharpen your tactics, one position at a time.',
      children: [
        Row(
          children: const [
            Expanded(
              child: _StatTile(
                icon: Icons.local_fire_department_outlined,
                value: '0',
                label: 'Day streak',
              ),
            ),
            SizedBox(width: Space.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.check_circle_outline_rounded,
                value: '—',
                label: 'Accuracy',
              ),
            ),
            SizedBox(width: Space.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.trending_up_rounded,
                value: '800',
                label: 'Rating',
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Themes'),
        GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: Space.sm,
          crossAxisSpacing: Space.sm,
          childAspectRatio: 1.35,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (icon, title, subtitle) in categories)
              KnightlyCard(
                padding: const EdgeInsets.all(Space.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    IconBadge(icon: icon, size: 36),
                    const Spacer(),
                    Text(title, style: text.titleSmall),
                    Text(
                      subtitle,
                      style: text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.md),
        Center(
          child: Text(
            'Puzzles unlock in an upcoming update.',
            style: text.bodySmall,
          ),
        ),
      ],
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
          Text(value, style: text.headlineSmall),
          Text(label, style: text.bodySmall),
        ],
      ),
    );
  }
}
