import 'package:material_ui/material_ui.dart';

import '../theme/knightly_colors.dart';
import '../theme/knightly_spacing.dart';

enum KnightlyCardTone { light, dark }

/// The standard Knightly surface: a softly bordered, rounded card with an
/// optional tap handler and a gentle press-scale animation.
class KnightlyCard extends StatefulWidget {
  const KnightlyCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.lg),
    this.tone = KnightlyCardTone.light,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final KnightlyCardTone tone;

  @override
  State<KnightlyCard> createState() => _KnightlyCardState();
}

class _KnightlyCardState extends State<KnightlyCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.tone == KnightlyCardTone.dark;
    final decoration = BoxDecoration(
      color: dark ? KnightlyColors.navy : KnightlyColors.surface,
      borderRadius: Radii.card,
      border: dark ? null : Border.all(color: KnightlyColors.outline),
      boxShadow: [
        BoxShadow(
          color: KnightlyColors.navy.withValues(alpha: dark ? 0.22 : 0.05),
          blurRadius: dark ? 24 : 16,
          offset: const Offset(0, 8),
        ),
      ],
    );

    Widget content = Padding(padding: widget.padding, child: widget.child);
    if (dark) {
      content = DefaultTextStyle.merge(
        style: const TextStyle(color: KnightlyColors.ivory),
        child: IconTheme.merge(
          data: const IconThemeData(color: KnightlyColors.ivory),
          child: content,
        ),
      );
    }

    return AnimatedScale(
      scale: _pressed ? 0.98 : 1,
      duration: Motion.fast,
      curve: Motion.curve,
      child: DecoratedBox(
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: Radii.card,
            onTap: widget.onTap,
            onHighlightChanged: _setPressed,
            child: content,
          ),
        ),
      ),
    );
  }
}
