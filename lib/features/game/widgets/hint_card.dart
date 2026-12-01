import 'package:material_ui/material_ui.dart';

import '../../../core/theme/knightly_colors.dart';
import '../../../core/theme/knightly_spacing.dart';
import '../../../core/widgets/common.dart';
import '../game_controller.dart';

/// Explains the suggested move shown as an arrow on the board.
class HintCard extends StatelessWidget {
  const HintCard({super.key, required this.hint, required this.onClose});

  final Hint hint;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Space.sm),
      padding: const EdgeInsets.fromLTRB(
        Space.md,
        Space.sm,
        Space.xs,
        Space.md,
      ),
      decoration: BoxDecoration(
        color: KnightlyColors.surface,
        borderRadius: Radii.tile,
        border: Border.all(color: const Color(0x664C9B75)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Icon(
              Icons.lightbulb_rounded,
              color: KnightlyColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Try ${hint.san}',
                        style: text.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (hint.evaluation != null) ...[
                      const SizedBox(width: Space.xs),
                      Tag(hint.evaluation!.display),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(hint.explanation, style: text.bodyMedium),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Hide hint',
            onPressed: onClose,
            icon: const Icon(Icons.close_rounded, size: 20),
            color: KnightlyColors.inkFaint,
          ),
        ],
      ),
    );
  }
}
