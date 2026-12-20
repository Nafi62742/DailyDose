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

  const AppNavItem({required this.icon, required this.selectedIcon, required this.label, this.badge = 0});
}

/// Floating, rounded bottom bar. Every tab gets the same width; the selected
/// one shows a tinted capsule behind its icon and a bold label under it.
/// Taller than Material's default and with large hit areas, since the main
/// user may be elderly.
class AppNavBar extends StatelessWidget {
  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AppNavBar({super.key, required this.items, required this.selectedIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    // The bar grows with the text size so nothing gets cut off.
    final height = AppScale.size(context, 76);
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
          // A minimum, not a fixed height: the bar grows if its content
          // needs more room, and never stretches past it.
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: cs.surfaceContainer,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.4)),
            boxShadow: [
              BoxShadow(
                color: cs.shadow.withValues(alpha: t.brightness == Brightness.dark ? 0.4 : 0.10),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.max,
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: items[i],
                    selected: i == selectedIndex,
                    showLabel: idleLabels || i == selectedIndex,
                    onTap: () {
                      if (i != selectedIndex) HapticFeedback.selectionClick();
                      onSelected(i);
                    },
                  ),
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
  final bool showLabel;
  final VoidCallback onTap;
  const _NavButton({required this.item, required this.selected, required this.showLabel, required this.onTap});

  static const _duration = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final cs = t.colorScheme;
    final iconColor = selected ? cs.onPrimaryContainer : cs.onSurfaceVariant;
    final labelColor = selected ? cs.onSurface : cs.onSurfaceVariant;
    final iconSize = AppScale.size(context, 26).clamp(24.0, 36.0);
    final pillHeight = AppScale.size(context, 34);
    final pillWidth = AppScale.size(context, 60);

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Capsule behind the icon. Its width is capped by the tab's
              // width so it never spills into a neighbour on narrow phones.
              LayoutBuilder(
                builder: (context, c) => AnimatedContainer(
                  duration: _duration,
                  curve: Curves.easeOutCubic,
                  width: selected ? pillWidth.clamp(0.0, c.maxWidth) : pillHeight.clamp(0.0, c.maxWidth),
                  height: pillHeight,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected ? cs.primaryContainer : cs.primaryContainer.withValues(alpha: 0),
                    borderRadius: BorderRadius.circular(pillHeight / 2),
                  ),
                  child: Badge(
                    isLabelVisible: item.badge > 0,
                    label: Text(L10n.n(item.badge)),
                    backgroundColor: cs.error,
                    child: Icon(selected ? item.selectedIcon : item.icon, color: iconColor, size: iconSize),
                  ),
                ),
              ),
              if (showLabel) ...[
                const SizedBox(height: 4),
                // One line, shrunk to fit if a long label (or a big text
                // size) doesn't fit the tab: never broken mid-word or cut.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: AnimatedDefaultTextStyle(
                    duration: _duration,
                    style: (t.textTheme.labelMedium ?? const TextStyle()).copyWith(
                      color: labelColor,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    child: Text(item.label, maxLines: 1, softWrap: false),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
