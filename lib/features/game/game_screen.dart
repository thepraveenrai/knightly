import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../chess/chess.dart';
import '../../chessboard/chessboard.dart';
import '../shared/app_board.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../play/bot_avatar.dart';
import '../shell/app_shell.dart';
import '../../app/router.dart';
import '../../data/settings.dart';
import 'game_controller.dart';
import 'widgets/game_over_sheet.dart';
import 'widgets/hint_card.dart';
import 'widgets/move_list.dart';
import 'widgets/player_bar.dart';

/// Plays a game — Pass & Play or against a bot — on one shared layout.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, required this.setup});

  final GameSetup setup;

  static String sideName(Side side) => side == Side.white ? 'White' : 'Black';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = gameControllerProvider(setup);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final game = state.game;
    final bot = setup.bot;

    ref.listen(provider.select((s) => s.game.status), (prev, next) {
      if (prev != null && prev.isOngoing && next.isOver) {
        showGameOverSheet(
          context,
          status: next,
          moveCount: ref.read(provider).game.moves.length,
          playerSide: setup.playerSide,
          opponentName: bot?.name,
          onRematch: controller.restart,
          onReview: () => context.push(Routes.review(controller.gameId)),
          onGoHome: () {
            // Switch the tab underneath to Home, then slide the game away
            // with the normal page animation (go() would cut instantly).
            shellTabRequest.value = 0;
            final nav = Navigator.of(context, rootNavigator: true);
            if (nav.canPop()) {
              nav.popUntil((route) => route.isFirst);
            } else {
              context.go(Routes.home);
            }
          },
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
    final hint = state.hint;
    final pieces = ref.watch(boardSettingsProvider).pieceSet;

    Widget bar(Side side) {
      final isBot = setup.isComputer && side != setup.playerSide;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.sm),
        child: PlayerBar(
          pieceSet: pieces,
          side: side,
          game: game,
          name: !setup.isComputer
              ? sideName(side)
              : isBot
              ? '${bot!.name} · ${bot.rating}'
              : 'You',
          avatar: isBot
              ? BotAvatar(
                  bot: bot!,
                  active: game.status.isOngoing && game.turn == side,
                )
              : null,
          thinking: isBot && state.isThinking,
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(setup.isComputer ? 'vs ${bot!.name}' : 'Pass & Play'),
        actions: [
          PopupMenuButton<_MenuAction>(
            icon: const Icon(Icons.more_horiz_rounded),
            onSelected: (action) => switch (action) {
              _MenuAction.autoRotate => controller.setAutoRotate(
                !state.autoRotate,
              ),
              _MenuAction.copyPgn => _copyPgn(context, controller),
              _MenuAction.appearance => context.push(Routes.settings),
              _MenuAction.newGame => _confirmNewGame(context, controller),
              _MenuAction.abort => _confirmAbort(context, controller),
            },
            itemBuilder: (context) => [
              if (!setup.isComputer)
                CheckedPopupMenuItem(
                  value: _MenuAction.autoRotate,
                  checked: state.autoRotate,
                  child: const Text('Rotate board each turn'),
                ),
              const PopupMenuItem(
                value: _MenuAction.appearance,
                child: Text('Board & pieces'),
              ),
              const PopupMenuItem(
                value: _MenuAction.copyPgn,
                child: Text('Copy PGN'),
              ),
              const PopupMenuItem(
                value: _MenuAction.newGame,
                child: Text('New game'),
              ),
              if (game.status.isOngoing && game.moves.isNotEmpty) ...[
                const PopupMenuDivider(),
                const PopupMenuItem(
                  key: ValueKey('abort-game'),
                  value: _MenuAction.abort,
                  child: Text(
                    'Abort game',
                    style: TextStyle(color: KnightlyColors.danger),
                  ),
                ),
              ],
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
                      bar(topSide),
                      const SizedBox(height: Space.xs),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 560),
                          child: Stack(
                            children: [
                              AppBoard(
                                key: const ValueKey('game-board'),
                                position: game.position,
                                orientation: state.orientation,
                                interactiveSide: controller.canPlayerMove
                                    ? game.turn
                                    : null,
                                selected: state.selected,
                                legalTargets: state.legalTargets,
                                lastMove: last == null
                                    ? null
                                    : (from: last.from, to: last.to),
                                checkSquare: game.checkedKingSquare,
                                arrows: hint == null
                                    ? const []
                                    : [BoardArrow(hint.from, hint.to)],
                                onSquareTap: controller.tapSquare,
                                onDragStart: controller.select,
                                onDrop: controller.dropPiece,
                              ),
                              if (state.pendingPromotion != null)
                                Positioned.fill(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: PromotionPicker(
                                      pieceSet: pieces,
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
                      bar(bottomSide),
                      AnimatedSize(
                        duration: Motion.medium,
                        curve: Motion.curve,
                        child: Column(
                          children: [
                            if (hint != null) ...[
                              const SizedBox(height: Space.sm),
                              HintCard(
                                hint: hint,
                                onClose: controller.dismissHint,
                              ),
                            ],
                            if (state.engineError != null) ...[
                              const SizedBox(height: Space.sm),
                              _EngineErrorBanner(
                                message: state.engineError!,
                                onRetry: setup.isComputer
                                    ? controller.retryBot
                                    : null,
                              ),
                            ],
                          ],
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
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.sm,
                0,
                Space.sm,
                Space.xs,
              ),
              child: Row(
                children: [
                  ControlButton(
                    icon: Icons.undo_rounded,
                    label: setup.isComputer ? 'Takeback' : 'Undo',
                    onPressed: controller.canUndo ? controller.undo : null,
                  ),
                  ControlButton(
                    icon: state.hint != null
                        ? Icons.lightbulb_rounded
                        : Icons.lightbulb_outline_rounded,
                    label: 'Hint',
                    loading: state.hintLoading,
                    onPressed: controller.canPlayerMove
                        ? controller.requestHint
                        : null,
                  ),
                  ControlButton(
                    icon: Icons.swap_vert_rounded,
                    label: 'Flip',
                    onPressed: controller.flipBoard,
                  ),
                  ControlButton(
                    icon: Icons.flag_outlined,
                    label: 'Resign',
                    onPressed: game.status.isOngoing && game.moves.isNotEmpty
                        ? () => _confirmResign(context, controller)
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyPgn(BuildContext context, GameController controller) async {
    await Clipboard.setData(ClipboardData(text: controller.pgn()));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('PGN copied to clipboard')));
  }

  Future<void> _confirmNewGame(
    BuildContext context,
    GameController controller,
  ) async {
    if (controller.game.moves.isEmpty) return;
    final ok = await _confirm(
      context,
      title: 'Start a new game?',
      message: controller.game.status.isOngoing
          ? 'The current game will be discarded.'
          : 'Your finished game is saved in your history.',
      confirmLabel: 'New game',
    );
    if (ok) controller.restart();
  }

  Future<void> _confirmAbort(
    BuildContext context,
    GameController controller,
  ) async {
    final ok = await _confirm(
      context,
      title: 'Abort this game?',
      message:
          'The game will be discarded — no result is recorded and it won\'t '
          'appear in your history.',
      confirmLabel: 'Abort',
      destructive: true,
    );
    if (!ok) return;
    await controller.abort();
    if (!context.mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.home);
    }
  }

  Future<void> _confirmResign(
    BuildContext context,
    GameController controller,
  ) async {
    final side = setup.playerSide ?? controller.game.turn;
    final ok = await _confirm(
      context,
      title: setup.isComputer
          ? 'Resign this game?'
          : '${sideName(side)} resigns?',
      message: setup.isComputer
          ? '${setup.bot!.name} will be awarded the win.'
          : '${sideName(side.opposite)} will be awarded the win.',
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
            style: FilledButton.styleFrom(
              backgroundColor: destructive ? KnightlyColors.danger : null,
              minimumSize: const Size(64, 44),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

enum _MenuAction { autoRotate, appearance, copyPgn, newGame, abort }

class _EngineErrorBanner extends StatelessWidget {
  const _EngineErrorBanner({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Space.sm),
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x1AB5524A),
        borderRadius: Radii.tile,
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: KnightlyColors.danger,
            size: 20,
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(message, style: Theme.of(context).textTheme.bodySmall),
          ),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

/// Icon-over-label control used under the board.
class ControlButton extends StatelessWidget {
  const ControlButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? KnightlyColors.navy : KnightlyColors.inkFaint;
    return Expanded(
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          onTap: loading ? null : onPressed,
          borderRadius: Radii.tile,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: loading
                      ? const Padding(
                          padding: EdgeInsets.all(3),
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: KnightlyColors.gold,
                          ),
                        )
                      : Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelMedium
                        ?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
