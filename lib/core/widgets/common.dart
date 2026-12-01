import 'package:material_ui/material_ui.dart';

import '../theme/knightly_colors.dart';
import '../theme/knightly_spacing.dart';

/// Small uppercase label shown above a group of content ("TODAY", "COURSES").
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: color ?? KnightlyColors.goldDeep),
    );
  }
}

/// Section title with an optional trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleLarge),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

/// Pill-shaped status tag ("Coming soon", "New", "Mate in 2").
class Tag extends StatelessWidget {
  const Tag(
    this.label, {
    super.key,
    this.background = KnightlyColors.surfaceMuted,
    this.foreground = KnightlyColors.inkMuted,
    this.icon,
  });

  const Tag.gold(this.label, {super.key, this.icon})
    : background = const Color(0x33C8A96B),
      foreground = KnightlyColors.goldDeep;

  const Tag.onDark(this.label, {super.key, this.icon})
    : background = const Color(0x26F7F3EA),
      foreground = KnightlyColors.goldSoft;

  final String label;
  final Color background;
  final Color foreground;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: background, borderRadius: Radii.chip),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: foreground, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rounded icon badge used at the start of list tiles and cards.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.background = KnightlyColors.surfaceMuted,
    this.foreground = KnightlyColors.navy,
    this.size = 44,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: foreground, size: size * 0.5),
    );
  }
}

/// Thin rounded progress bar in brand colours.
class KnightlyProgressBar extends StatelessWidget {
  const KnightlyProgressBar({
    super.key,
    required this.value,
    this.color = KnightlyColors.gold,
    this.track = KnightlyColors.surfaceMuted,
    this.height = 6,
  });

  final double value;
  final Color color;
  final Color track;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: Radii.chip,
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: track)),
            FractionallySizedBox(
              widthFactor: value.clamp(0, 1),
              child: ColoredBox(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Knightly logo mark, cropped into a rounded tile.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: SizedBox.square(
        dimension: size,
        // The mark sits in the middle of the source image; zoom in on it.
        child: Transform.scale(
          scale: 1.55,
          child: Image.asset(
            'assets/brand/logo.jpg',
            fit: BoxFit.cover,
            semanticLabel: 'Knightly',
          ),
        ),
      ),
    );
  }
}

/// Consistent page scaffold for the main tabs: large serif title, optional
/// subtitle and trailing widget, then scrolling content with brand gutters.
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.gutter,
          Space.lg,
          Space.gutter,
          Space.xxl,
        ),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.headlineLarge),
                    if (subtitle != null) ...[
                      const SizedBox(height: Space.xxs),
                      Text(subtitle!, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: Space.lg),
          ...children,
        ],
      ),
    );
  }
}
