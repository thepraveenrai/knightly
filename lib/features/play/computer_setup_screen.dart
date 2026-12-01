import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../chess/chess.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import 'bot_avatar.dart';

enum _ColorChoice { white, random, black }

/// Choose a bot and a colour, then start a game against the computer.
class ComputerSetupScreen extends ConsumerStatefulWidget {
  const ComputerSetupScreen({super.key, this.initialBotId});

  /// Bot to preselect (e.g. the card tapped in "Meet the bots").
  final String? initialBotId;

  @override
  ConsumerState<ComputerSetupScreen> createState() =>
      _ComputerSetupScreenState();
}

class _ComputerSetupScreenState extends ConsumerState<ComputerSetupScreen> {
  @override
  void initState() {
    super.initState();
    // Start Stockfish while the player chooses, so the first reply is quick.
    unawaited(
      ref.read(chessEngineProvider).newGame().catchError((Object _) {}),
    );
  }

  late BotProfile _bot = widget.initialBotId == null
      ? Bots.all.first
      : Bots.byId(widget.initialBotId!);
  _ColorChoice _color = _ColorChoice.white;

  void _start() {
    final side = switch (_color) {
      _ColorChoice.white => Side.white,
      _ColorChoice.black => Side.black,
      _ColorChoice.random => math.Random().nextBool() ? Side.white : Side.black,
    };
    context.push(Routes.computerGame(botId: _bot.id, side: side));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Play the Computer')),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  Space.gutter,
                  Space.xs,
                  Space.gutter,
                  Space.lg,
                ),
                children: [
                  _SelectedBotHeader(bot: _bot),
                  const SizedBox(height: Space.lg),
                  const SectionHeader(title: 'Choose your opponent'),
                  for (final bot in Bots.all)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Space.xs),
                      child: _BotTile(
                        bot: bot,
                        selected: bot.id == _bot.id,
                        onTap: () => setState(() => _bot = bot),
                      ),
                    ),
                  const SizedBox(height: Space.lg),
                  const SectionHeader(title: 'Play as'),
                  SegmentedButton<_ColorChoice>(
                    segments: const [
                      ButtonSegment(
                        value: _ColorChoice.white,
                        label: Text('White'),
                      ),
                      ButtonSegment(
                        value: _ColorChoice.random,
                        label: Text('Random'),
                      ),
                      ButtonSegment(
                        value: _ColorChoice.black,
                        label: Text('Black'),
                      ),
                    ],
                    selected: {_color},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => _color = s.first),
                    style: SegmentedButton.styleFrom(
                      selectedBackgroundColor: KnightlyColors.navy,
                      selectedForegroundColor: KnightlyColors.ivory,
                      side: const BorderSide(color: KnightlyColors.outline),
                      textStyle: text.labelLarge,
                      minimumSize: const Size(0, 48),
                    ),
                  ),
                  const SizedBox(height: Space.md),
                  Text(
                    'Hints and takebacks are always available — use them to '
                    'learn. Everything runs on your device, no internet needed.',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.gutter,
                Space.xs,
                Space.gutter,
                Space.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const ValueKey('start-computer-game'),
                  onPressed: _start,
                  child: Text('Play ${_bot.name}'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedBotHeader extends StatelessWidget {
  const _SelectedBotHeader({required this.bot});

  final BotProfile bot;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AnimatedSwitcher(
      duration: Motion.medium,
      child: Row(
        key: ValueKey(bot.id),
        children: [
          BotAvatar(bot: bot, size: 64),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bot.name, style: text.headlineMedium),
                const SizedBox(height: 2),
                Eyebrow('${bot.level} · ${bot.rating}'),
                const SizedBox(height: Space.xxs),
                Text(bot.tagline, style: text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BotTile extends StatelessWidget {
  const _BotTile({
    required this.bot,
    required this.selected,
    required this.onTap,
  });

  final BotProfile bot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: Radii.tile,
        child: AnimatedContainer(
          duration: Motion.fast,
          padding: const EdgeInsets.symmetric(
            horizontal: Space.sm,
            vertical: Space.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? KnightlyColors.surface : Colors.transparent,
            borderRadius: Radii.tile,
            border: Border.all(
              color: selected ? KnightlyColors.gold : KnightlyColors.outline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              BotAvatar(bot: bot),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(bot.name, style: text.titleSmall),
                    Text(bot.level, style: text.bodySmall),
                  ],
                ),
              ),
              Text('${bot.rating}', style: text.labelLarge),
              const SizedBox(width: Space.xs),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? KnightlyColors.gold : KnightlyColors.outline,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
