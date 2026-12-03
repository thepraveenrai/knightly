import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/knightly_colors.dart';
import '../../core/theme/knightly_spacing.dart';

/// Asks the tab shell to switch tabs (index into [AppShell.destinations]).
///
/// Lets a full-screen page (like a finished game) switch the tab underneath
/// itself before animating away, so leaving reveals the right tab smoothly.
final shellTabRequest = ValueNotifier<int?>(null);

/// Bottom-navigation scaffold hosting the five primary tabs.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const destinations = _destinations;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    shellTabRequest.addListener(_onTabRequest);
  }

  @override
  void dispose() {
    shellTabRequest.removeListener(_onTabRequest);
    super.dispose();
  }

  void _onTabRequest() {
    final index = shellTabRequest.value;
    if (index == null) return;
    shellTabRequest.value = null;
    // Reset the tab to its root so it opens cleanly.
    widget.shell.goBranch(index, initialLocation: true);
  }

  StatefulNavigationShell get shell => widget.shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: KnightlyColors.surface,
          border: Border(top: BorderSide(color: KnightlyColors.outline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              children: [
                for (var i = 0; i < _destinations.length; i++)
                  Expanded(
                    child: _NavItem(
                      icon: _destinations[i].icon,
                      activeIcon: _destinations[i].active,
                      label: _destinations[i].label,
                      selected: shell.currentIndex == i,
                      onTap: () => shell.goBranch(
                        i,
                        initialLocation: i == shell.currentIndex,
                      ),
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

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? KnightlyColors.navy : KnightlyColors.inkFaint;
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        highlightShape: BoxShape.rectangle,
        containedInkWell: true,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: Motion.medium,
              curve: Motion.curve,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? const Color(0x2EC8A96B) : Colors.transparent,
                borderRadius: Radii.chip,
              ),
              child: Icon(selected ? activeIcon : icon, color: color, size: 24),
            ),
            const SizedBox(height: 3),
            // Scales down instead of overflowing at large system font sizes.
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    letterSpacing: 0.2,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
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

const _destinations = [
  (icon: Icons.home_outlined, active: Icons.home_rounded, label: 'Home'),
  (
    icon: Icons.play_circle_outline_rounded,
    active: Icons.play_circle_rounded,
    label: 'Play',
  ),
  (icon: Icons.school_outlined, active: Icons.school_rounded, label: 'Learn'),
  (
    icon: Icons.extension_outlined,
    active: Icons.extension_rounded,
    label: 'Puzzles',
  ),
  (
    icon: Icons.person_outline_rounded,
    active: Icons.person_rounded,
    label: 'Profile',
  ),
];
