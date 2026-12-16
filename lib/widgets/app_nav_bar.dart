import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/utils/app_scale.dart';
import '../core/utils/l10n.dart';

class AppNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;

  /// Red counter on the icon (e.g. late/missed items on Today); 0 hides it.
  final int badge;

  const AppNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge = 0,
  });
}

/// Floating pill-shaped bottom bar. The selected tab grows into a tinted
/// capsule showing its icon and label; the others show icon + small label.
/// Taller than Material's default and with large hit areas, since the main
/// user may be elderly.
class AppNavBar extends StatelessWidget {
  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    // The bar grows with the text size so labels never get clipped.
    final height = AppScale.size(context, 72);
    // At very large text the unselected tabs drop their labels and show
    // icons only (the selected tab still shows its name, and screen readers
    // still read every label).
    final idleLabels = AppScale.of(context) <= 1.45;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: cs.surfaceContainer,
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withValues(
                  alpha: t.brightness == Brightness.dark ? 0.4 : 0.10,
                ),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                _NavButton(
                  item: items[i],
                  selected: i == selectedIndex,
                  showIdleLabel: idleLabels,
                  onTap: () {
                    if (i != selectedIndex) HapticFeedback.selectionClick();
                    onSelected(i);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final AppNavItem item;
  final bool selected;
  final bool showIdleLabel;
  final VoidCallback onTap;
  const _NavButton({
    required this.item,
    required this.selected,
    required this.showIdleLabel,
    required this.onTap,
  });

  static const _duration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final fg = selected ? cs.onPrimaryContainer : cs.onSurfaceVariant;
    final pill = AppScale.size(context, 52);

    final icon = Badge(
      isLabelVisible: item.badge > 0,
      label: Text(L10n.n(item.badge)),
      backgroundColor: cs.error,
      child: Icon(
        selected ? item.selectedIcon : item.icon,
        color: fg,
        size: AppScale.size(context, 26),
      ),
    );

    return Expanded(
      // The selected tab takes more room so its label fits beside the icon.
      flex: selected ? 5 : 3,
      child: Semantics(
        selected: selected,
        button: true,
        label: item.label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Center(
            child: AnimatedContainer(
              duration: _duration,
              curve: Curves.easeOutCubic,
              height: pill,
              padding: EdgeInsets.symmetric(horizontal: selected ? 14 : 6),
              decoration: BoxDecoration(
                color: selected ? cs.primaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(pill / 2),
              ),
              child: AnimatedSwitcher(
                duration: _duration,
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: selected
                    ? Row(
                        key: const ValueKey('selected'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          icon,
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: t.textTheme.labelLarge?.copyWith(
                                color: fg,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        key: const ValueKey('idle'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          icon,
                          if (showIdleLabel) ...[
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: t.textTheme.labelSmall?.copyWith(
                                color: fg,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
