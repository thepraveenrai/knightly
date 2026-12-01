import 'package:material_ui/material_ui.dart';

import '../../../chess/chess.dart';
import '../../../core/theme/knightly_colors.dart';
import '../../../core/theme/knightly_spacing.dart';

/// Horizontal, auto-scrolling list of moves in SAN.
class MoveList extends StatefulWidget {
  const MoveList({super.key, required this.moves});

  final List<MoveRecord> moves;

  @override
  State<MoveList> createState() => _MoveListState();
}

class _MoveListState extends State<MoveList> {
  final _scroll = ScrollController();

  @override
  void didUpdateWidget(MoveList old) {
    super.didUpdateWidget(old);
    if (widget.moves.length != old.moves.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_scroll.hasClients) return;
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: Motion.medium,
          curve: Motion.curve,
        );
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final moves = widget.moves;

    if (moves.isEmpty) {
      return SizedBox(
        height: 36,
        child: Center(child: Text('White moves first', style: text.bodySmall)),
      );
    }

    return SizedBox(
      height: 36,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.gutter),
        itemCount: moves.length,
        itemBuilder: (context, i) {
          final m = moves[i];
          final isLast = i == moves.length - 1;
          final showNumber = m.side == Side.white || i == 0;
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showNumber)
                Padding(
                  padding: EdgeInsets.only(left: i == 0 ? 0 : 6, right: 2),
                  child: Text(
                    m.side == Side.white
                        ? '${m.moveNumber}.'
                        : '${m.moveNumber}…',
                    style: text.bodySmall?.copyWith(
                      color: KnightlyColors.inkFaint,
                    ),
                  ),
                ),
              AnimatedContainer(
                duration: Motion.fast,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: isLast ? KnightlyColors.navy : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  m.san,
                  style: text.labelMedium?.copyWith(
                    color: isLast ? KnightlyColors.ivory : KnightlyColors.ink,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
