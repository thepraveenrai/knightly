import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../chess/chess.dart';
import '../../chessboard/chessboard.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import 'game_controller.dart';
import 'widgets/game_over_sheet.dart';
import 'widgets/move_list.dart';
import 'widgets/player_bar.dart';

/// Offline two-player ("Pass & Play") game on a single device.
class LocalGameScreen extends ConsumerWidget {
  const LocalGameScreen({super.key});

  static String sideName(Side side) => side == Side.white ? 'White' : 'Black';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(localGameProvider);
    final controller = ref.read(localGameProvider.notifier);
    final game = state.game;

    ref.listen(localGameProvider.select((s) => s.game.status), (prev, next) {
      if (prev != null && prev.isOngoing && next.isOver) {
        showGameOverSheet(
          context,
          status: next,
          moveCount: ref.read(localGameProvider).game.moves.length,
          onRematch: controller.restart,
          onUndo:
              next.reason == GameEndReason.resignation ||
                  next.reason == GameEndReason.checkmate
              ? controller.undo
              : null,
        );
      }
    });

    final topSide = state.orientation.opposite;
    final bottomSide = state.orientation;
    final last = game.lastMove;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pass & Play'),
        actions: [
          PopupMenuButton<_MenuAction>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (action) => switch (action) {
              _MenuAction.autoRotate => controller.setAutoRotate(
                !state.autoRotate,
              ),
              _MenuAction.newGame => _confirmNewGame(context, controller),
            },
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: _MenuAction.autoRotate,
                checked: state.autoRotate,
                child: const Text('Rotate board each turn'),
              ),
              const PopupMenuItem(
                value: _MenuAction.newGame,
                child: Text('New game'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.sm,
                        ),
                        child: PlayerBar(
                          side: topSide,
                          name: sideName(topSide),
                          game: game,
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Stack(
                            children: [
                              KnightlyBoard(
                                key: const ValueKey('local-board'),
                                position: game.position,
                                orientation: state.orientation,
                                interactiveSide: game.status.isOngoing
                                    ? game.turn
                                    : null,
                                selected: state.selected,
                                legalTargets: state.legalTargets,
                                lastMove: last == null
                                    ? null
                                    : (from: last.from, to: last.to),
                                checkSquare: game.checkedKingSquare,
                                onSquareTap: controller.tapSquare,
                                onDragStart: controller.select,
                                onDrop: controller.dropPiece,
                              ),
                              if (state.pendingPromotion != null)
                                Positioned.fill(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: PromotionPicker(
                                      side: game.turn,
                                      onSelected: controller.completePromotion,
                                      onCancel: controller.cancelPromotion,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: Space.xs),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.sm,
                        ),
                        child: PlayerBar(
                          side: bottomSide,
                          name: sideName(bottomSide),
                          game: game,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(),
            const SizedBox(height: Space.xs),
            MoveList(moves: game.moves),
            const SizedBox(height: Space.xs),
            _GameControls(
              canUndo: game.canUndo || game.resignedBy != null,
              canResign: game.status.isOngoing && game.moves.isNotEmpty,
              onUndo: controller.undo,
              onFlip: controller.flipBoard,
              onResign: () => _confirmResign(context, controller, game.turn),
              onNewGame: () => _confirmNewGame(context, controller),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmNewGame(
    BuildContext context,
    GameController controller,
  ) async {
    if (controller.game.moves.isEmpty) return;
    final ok = await _confirm(
      context,
      title: 'Start a new game?',
      message: 'The current game will be cleared.',
      confirmLabel: 'New game',
    );
    if (ok) controller.restart();
  }

  Future<void> _confirmResign(
    BuildContext context,
    GameController controller,
    Side side,
  ) async {
    final ok = await _confirm(
      context,
      title: '${sideName(side)} resigns?',
      message: '${sideName(side.opposite)} will be awarded the win.',
      confirmLabel: 'Resign',
      destructive: true,
    );
    if (ok) controller.resign();
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: KnightlyColors.danger,
                    minimumSize: const Size(64, 44),
                  )
                : FilledButton.styleFrom(minimumSize: const Size(64, 44)),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

enum _MenuAction { autoRotate, newGame }

class _GameControls extends StatelessWidget {
  const _GameControls({
    required this.canUndo,
    required this.canResign,
    required this.onUndo,
    required this.onFlip,
    required this.onResign,
    required this.onNewGame,
  });

  final bool canUndo;
  final bool canResign;
  final VoidCallback onUndo;
  final VoidCallback onFlip;
  final VoidCallback onResign;
  final VoidCallback onNewGame;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.sm, 0, Space.sm, Space.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _ControlButton(
            icon: Icons.undo_rounded,
            label: 'Undo',
            onPressed: canUndo ? onUndo : null,
          ),
          _ControlButton(
            icon: Icons.swap_vert_rounded,
            label: 'Flip',
            onPressed: onFlip,
          ),
          _ControlButton(
            icon: Icons.flag_outlined,
            label: 'Resign',
            onPressed: canResign ? onResign : null,
          ),
          _ControlButton(
            icon: Icons.refresh_rounded,
            label: 'New',
            onPressed: onNewGame,
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? KnightlyColors.navy : KnightlyColors.inkFaint;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: Radii.tile,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 2),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium
                    ?.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
