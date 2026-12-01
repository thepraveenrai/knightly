import 'package:material_ui/material_ui.dart';

import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const achievements = [
    (Icons.flag_rounded, 'First Victory'),
    (Icons.castle_outlined, 'Castled!'),
    (Icons.extension_rounded, 'Puzzle Solver'),
    (Icons.local_fire_department_rounded, '7-Day Streak'),
    (Icons.school_rounded, 'Graduate'),
    (Icons.workspace_premium_rounded, 'Checkmate Artist'),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return TabPage(
      title: 'Profile',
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
                      'Your chess journey starts here',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.md),
        const KnightlyCard(
          padding: EdgeInsets.symmetric(vertical: Space.md),
          child: Row(
            children: [
              _Stat(value: '0', label: 'Games'),
              _Divider(),
              _Stat(value: '0', label: 'Wins'),
              _Divider(),
              _Stat(value: '0', label: 'Lessons'),
              _Divider(),
              _Stat(value: '0', label: 'Puzzles'),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Achievements'),
        GridView.count(
          crossAxisCount: 3,
          mainAxisSpacing: Space.sm,
          crossAxisSpacing: Space.sm,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final (icon, label) in achievements)
              KnightlyCard(
                padding: const EdgeInsets.all(Space.sm),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: KnightlyColors.outline, size: 30),
                    const SizedBox(height: Space.xs),
                    Text(
                      label,
                      style: text.labelMedium?.copyWith(
                        color: KnightlyColors.inkFaint,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader(title: 'Game history'),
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
                'Your finished games and their reviews will appear here.',
                style: text.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ],
    );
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
