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
import '../../core/widgets/knightly_card.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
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
    // Opened from the Knightly Engine card: bring its rating card into view.
    if (_customSelected) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealPicker());
    }
  }

  late BotProfile _bot = _initialBot();

  BotProfile _initialBot() {
    final id = widget.initialBotId;
    if (id == null) return Bots.all.first;
    if (Bots.isCustom(id)) {
      // Opened from the "Custom" card: use the last rating the player chose.
      return Bots.custom(ref.read(customBotRatingProvider));
    }
    return Bots.byId(id);
  }

  bool get _customSelected => Bots.isCustom(_bot.id);

  /// The rating card under the Knightly Engine tile.
  final _pickerKey = GlobalKey();

  /// Scrolls the rating card into view (once it has finished expanding).
  void _revealPicker({Duration after = Duration.zero}) {
    Future<void>.delayed(after, () {
      final target = _pickerKey.currentContext;
      if (!mounted || target == null || !target.mounted) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.9,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: Motion.medium,
        curve: Motion.curve,
      );
    });
  }

  void _setCustomRating(int rating) {
    ref.read(customBotRatingProvider.notifier).set(rating);
    setState(() => _bot = Bots.custom(rating));
  }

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
              // Not lazy: the Knightly Engine rating card near the bottom
              // must exist so it can be scrolled into view.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  Space.gutter,
                  Space.xs,
                  Space.gutter,
                  Space.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    const SizedBox(height: Space.sm),
                    const SectionHeader(title: 'Knightly Engine'),
                    _BotTile(
                      key: const ValueKey('bot-custom'),
                      bot: _customSelected
                          ? _bot
                          : Bots.custom(ref.watch(customBotRatingProvider)),
                      selected: _customSelected,
                      onTap: () {
                        setState(
                          () => _bot = Bots.custom(
                            ref.read(customBotRatingProvider),
                          ),
                        );
                        _revealPicker(after: Motion.medium);
                      },
                    ),
                    AnimatedSize(
                      key: _pickerKey,
                      duration: Motion.medium,
                      curve: Motion.curve,
                      alignment: Alignment.topCenter,
                      child: _customSelected
                          ? _RatingPicker(
                              rating: _bot.rating,
                              onChanged: _setCustomRating,
                            )
                          : const SizedBox(width: double.infinity),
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
                      onSelectionChanged: (s) =>
                          setState(() => _color = s.first),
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
                  child: Text(
                    _customSelected
                        ? 'Play ${_bot.name} (${_bot.rating})'
                        : 'Play ${_bot.name}',
                  ),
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

/// Rating slider for the custom bot, with fine +/- steps.
class _RatingPicker extends StatelessWidget {
  const _RatingPicker({required this.rating, required this.onChanged});

  final int rating;
  final ValueChanged<int> onChanged;

  static String _describe(int r) => switch (r) {
    < 800 => 'Beginner',
    < 1200 => 'Casual',
    < 1600 => 'Club player',
    < 2000 => 'Advanced',
    < 2300 => 'Expert',
    _ => 'Master',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: KnightlyCard(
        padding: const EdgeInsets.fromLTRB(Space.sm, Space.sm, Space.sm, 0),
        child: Column(
          children: [
            Row(
              children: [
                IconButton.outlined(
                  key: const ValueKey('custom-rating-down'),
                  tooltip: 'Lower rating',
                  onPressed: rating > Bots.customMin
                      ? () => onChanged(rating - Bots.customStep)
                      : null,
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        '$rating',
                        key: const ValueKey('custom-rating'),
                        style: text.displaySmall,
                      ),
                      Text(_describe(rating), style: text.bodySmall),
                    ],
                  ),
                ),
                IconButton.outlined(
                  key: const ValueKey('custom-rating-up'),
                  tooltip: 'Raise rating',
                  onPressed: rating < Bots.customMax
                      ? () => onChanged(rating + Bots.customStep)
                      : null,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            Slider(
              value: rating.toDouble(),
              min: Bots.customMin.toDouble(),
              max: Bots.customMax.toDouble(),
              divisions: (Bots.customMax - Bots.customMin) ~/ Bots.customStep,
              label: '$rating',
              activeColor: KnightlyColors.gold,
              inactiveColor: KnightlyColors.outline,
              onChanged: (v) => onChanged(v.round()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.xs,
                0,
                Space.xs,
                Space.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${Bots.customMin}', style: text.labelSmall),
                  Text('${Bots.customMax}', style: text.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BotTile extends StatelessWidget {
  const _BotTile({
    super.key,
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
