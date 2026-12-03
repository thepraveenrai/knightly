import 'package:dartchess/dartchess.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../chess/chess_game.dart';
import '../../chessboard/chessboard.dart';
import '../../core/theme/board_theme.dart';
import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/knightly_card.dart';
import '../../data/settings.dart';
import '../shared/app_board.dart';

/// Board and piece appearance, display options and app info.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  /// Italian Game position used to preview styles, with a selection showing.
  static final _preview = ChessGame.standard().playSanLine([
    'e4',
    'e5',
    'Nf3',
    'Nc6',
    'Bc4',
    'Bc5',
    'c3',
    'Nf6',
  ]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(boardSettingsProvider);
    final c = ref.read(boardSettingsProvider.notifier);
    final text = Theme.of(context).textTheme;
    final last = _preview.lastMove!;
    final d2 = Square.fromName('d2');

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          Space.gutter,
          Space.xs,
          Space.gutter,
          Space.xxl,
        ),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: IgnorePointer(
                child: AppBoard(
                  key: const ValueKey('settings-preview'),
                  position: _preview.position,
                  lastMove: (from: last.from, to: last.to),
                  selected: d2,
                  legalTargets: _preview.legalDestinationsFrom(d2),
                  animate: false,
                ),
              ),
            ),
          ),
          const SizedBox(height: Space.xs),
          Center(
            child: Text(
              '${s.boardTheme.name} · ${s.pieceSet.name} pieces'
              '${s.baseSet.supportsColors && s.pieceColors != PieceColors.original ? ' · ${s.pieceColors.name}' : ''}',
              style: text.bodySmall,
            ),
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader(title: 'Board'),
          _OptionRow(
            children: [
              for (final theme in BoardTheme.all)
                _OptionCard(
                  key: ValueKey('board-${theme.id}'),
                  label: theme.name,
                  selected: theme.id == s.boardTheme.id,
                  onTap: () => c.setBoardTheme(theme),
                  child: _BoardSwatch(theme: theme),
                ),
            ],
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader(title: 'Pieces'),
          _OptionRow(
            children: [
              for (final pieces in PieceSets.all)
                _OptionCard(
                  key: ValueKey('pieces-${pieces.id}'),
                  label: pieces.name,
                  selected: pieces.id == s.pieceSet.id,
                  onTap: () => c.setPieceSet(pieces),
                  child: _PieceSwatch(
                    pieces: BoardSettings.effective(pieces, s.pieceColors),
                    board: s.boardTheme,
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader(title: 'Piece colour'),
          if (!s.baseSet.supportsColors)
            Padding(
              padding: const EdgeInsets.only(bottom: Space.sm),
              child: Text(
                'Colours apply to the Knightly and Classic sets. '
                '${s.baseSet.name} keeps its original artwork colours.',
                style: text.bodySmall,
              ),
            ),
          Opacity(
            opacity: s.baseSet.supportsColors ? 1 : 0.45,
            child: _OptionRow(
              children: [
                for (final colors in PieceColors.all)
                  _OptionCard(
                    key: ValueKey('colors-${colors.id}'),
                    label: colors.name,
                    selected:
                        s.baseSet.supportsColors &&
                        colors.id == s.pieceColors.id,
                    onTap: s.baseSet.supportsColors
                        ? () => c.setPieceColors(colors)
                        : () {},
                    child: _PieceSwatch(
                      pieces: BoardSettings.effective(
                        s.baseSet.supportsColors
                            ? s.baseSet
                            : PieceSets.knightly,
                        colors,
                      ),
                      board: s.boardTheme,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader(title: 'Display'),
          KnightlyCard(
            padding: const EdgeInsets.symmetric(vertical: Space.xxs),
            child: Column(
              children: [
                SwitchListTile(
                  title: Text('Board coordinates', style: text.titleSmall),
                  subtitle: Text(
                    'Files and ranks on the board edges',
                    style: text.bodySmall,
                  ),
                  value: s.showCoordinates,
                  activeThumbColor: KnightlyColors.gold,
                  onChanged: c.setShowCoordinates,
                ),
                const Divider(indent: Space.md, endIndent: Space.md),
                SwitchListTile(
                  title: Text('Show legal moves', style: text.titleSmall),
                  subtitle: Text(
                    'Dots where the selected piece can go',
                    style: text.bodySmall,
                  ),
                  value: s.showLegalMoves,
                  activeThumbColor: KnightlyColors.gold,
                  onChanged: c.setShowLegalMoves,
                ),
                const Divider(indent: Space.md, endIndent: Space.md),
                SwitchListTile(
                  key: const ValueKey('sound-switch'),
                  title: Text('Sound effects', style: text.titleSmall),
                  subtitle: Text(
                    'Hear moves, captures, castling and checks',
                    style: text.bodySmall,
                  ),
                  value: s.sound,
                  activeThumbColor: KnightlyColors.gold,
                  onChanged: c.setSound,
                ),
                const Divider(indent: Space.md, endIndent: Space.md),
                SwitchListTile(
                  key: const ValueKey('haptics-switch'),
                  title: Text('Vibration', style: text.titleSmall),
                  subtitle: Text(
                    'Feel moves, captures and checks',
                    style: text.bodySmall,
                  ),
                  value: s.haptics,
                  activeThumbColor: KnightlyColors.gold,
                  onChanged: c.setHaptics,
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader(title: 'About'),
          KnightlyCard(
            padding: const EdgeInsets.symmetric(vertical: Space.xxs),
            child: Column(
              children: [
                ListTile(
                  leading: const LogoMark(size: 36),
                  title: Text('Knightly', style: text.titleSmall),
                  subtitle: Text(
                    'Every move makes you better.',
                    style: text.bodySmall,
                  ),
                ),
                const Divider(indent: Space.md, endIndent: Space.md),
                ListTile(
                  title: Text('Open-source licences', style: text.titleSmall),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Knightly',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: Space.xl),
          const SectionHeader(title: 'iQNex Apps'),
          KnightlyCard(
            padding: const EdgeInsets.symmetric(vertical: Space.xxs),
            child: ListTile(
              key: const ValueKey('iqnex-apps'),
              leading: const Icon(
                Icons.apps_rounded,
                color: KnightlyColors.goldDeep,
              ),
              title: Text('More apps from iQNex', style: text.titleSmall),
              subtitle: Text(
                'See our other apps on Google Play.',
                style: text.bodySmall,
              ),
              trailing: const Icon(Icons.open_in_new_rounded, size: 20),
              onTap: () => _openIqnexApps(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// iQNex's developer page on Google Play.
final _iqnexAppsUrl = Uri.parse(
  'https://play.google.com/store/apps/dev?id=9073424008369540959',
);

/// Opens iQNex's apps in the Play Store app (or the browser if Play isn't
/// available). The rest of Knightly stays fully offline; this only runs on tap.
Future<void> _openIqnexApps(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(
      _iqnexAppsUrl,
      mode: LaunchMode.externalApplication,
    );
  } on Object {
    opened = false;
  }
  if (!opened) {
    messenger.showSnackBar(
      const SnackBar(content: Text("Couldn't open Google Play right now.")),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 128,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.sm),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 92,
          child: Column(
            children: [
              AnimatedContainer(
                duration: Motion.fast,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  borderRadius: Radii.tile,
                  border: Border.all(
                    color: selected ? KnightlyColors.gold : Colors.transparent,
                    width: 2.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.md - 4),
                  child: SizedBox.square(dimension: 80, child: child),
                ),
              ),
              const SizedBox(height: Space.xxs),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.labelMedium?.copyWith(
                  color: selected
                      ? KnightlyColors.ink
                      : KnightlyColors.inkMuted,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A 4×4 corner of the board in the given theme.
class _BoardSwatch extends StatelessWidget {
  const _BoardSwatch({required this.theme});
  final BoardTheme theme;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        for (var i = 0; i < 16; i++)
          ColoredBox(
            color: (i ~/ 4 + i % 4).isEven
                ? theme.lightSquare
                : theme.darkSquare,
          ),
      ],
    );
  }
}

/// A white and a black knight in the given style, on the current board colours.
class _PieceSwatch extends StatelessWidget {
  const _PieceSwatch({required this.pieces, required this.board});
  final PieceSet pieces;
  final BoardTheme board;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: ColoredBox(
                  color: board.lightSquare,
                  child: FittedBox(
                    child: pieces.build(
                      const Piece(color: Side.white, role: Role.knight),
                      40,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ColoredBox(
                  color: board.darkSquare,
                  child: FittedBox(
                    child: pieces.build(
                      const Piece(color: Side.black, role: Role.knight),
                      40,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: ColoredBox(
                  color: board.darkSquare,
                  child: FittedBox(
                    child: pieces.build(
                      const Piece(color: Side.white, role: Role.pawn),
                      40,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ColoredBox(
                  color: board.lightSquare,
                  child: FittedBox(
                    child: pieces.build(
                      const Piece(color: Side.black, role: Role.pawn),
                      40,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
