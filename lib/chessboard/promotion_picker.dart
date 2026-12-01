import 'package:dartchess/dartchess.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/knightly_colors.dart';
import '../core/theme/knightly_spacing.dart';
import 'piece_set.dart';

/// Overlay shown on top of the board when a pawn reaches the last rank.
class PromotionPicker extends StatelessWidget {
  const PromotionPicker({
    super.key,
    required this.side,
    required this.onSelected,
    required this.onCancel,
    this.pieceSet = const GlyphPieceSet(),
  });

  final Side side;
  final ValueChanged<Role> onSelected;
  final VoidCallback onCancel;
  final PieceSet pieceSet;

  static const roles = [Role.queen, Role.rook, Role.bishop, Role.knight];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onCancel,
      child: ColoredBox(
        color: KnightlyColors.navyDeep.withValues(alpha: 0.55),
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: const BoxDecoration(
              color: KnightlyColors.surface,
              borderRadius: Radii.card,
              boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 30)],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Promote to',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: Space.sm),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final role in roles)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Material(
                          color: KnightlyColors.surfaceMuted,
                          borderRadius: Radii.tile,
                          child: InkWell(
                            key: ValueKey('promote-${role.name}'),
                            borderRadius: Radii.tile,
                            onTap: () => onSelected(role),
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: pieceSet.build(
                                Piece(color: side, role: role),
                                52,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
