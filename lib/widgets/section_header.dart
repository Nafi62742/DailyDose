import 'package:flutter/material.dart';

import '../core/utils/app_scale.dart';

import '../core/utils/schedule_builder.dart';

const sectionIcons = {
  DaySection.morning: Icons.wb_twilight_rounded,
  DaySection.afternoon: Icons.wb_sunny_rounded,
  DaySection.evening: Icons.wb_cloudy_rounded,
  DaySection.night: Icons.nights_stay_rounded,
};

/// Title row above a group of cards, with an optional icon and a trailing
/// counter like "2/3".
class SectionHeader extends StatelessWidget {
  final String title;
  final IconData? icon;
  final String? trailing;
  final EdgeInsetsGeometry padding;

  const SectionHeader(
    this.title, {
    super.key,
    this.icon,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 16, 4, 8),
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: padding,
      child: Row(children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: t.colorScheme.primary),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(title,
              style: t.textTheme.titleSmall?.copyWith(
                color: t.colorScheme.primary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
              )),
        ),
        if (trailing != null)
          Text(trailing!,
              style: t.textTheme.labelLarge?.copyWith(color: t.colorScheme.onSurfaceVariant)),
      ]),
    );
  }
}

/// A rounded card holding a column of list tiles, with dividers between
/// them — the settings-style group used on the Family tab and its screens.
class TileGroup extends StatelessWidget {
  final List<Widget> children;
  const TileGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      color: t.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) Divider(height: 1, indent: 56, color: t.colorScheme.outlineVariant.withValues(alpha: 0.5)),
          children[i],
        ],
      ]),
    );
  }
}

/// Leading icon in a tinted rounded square, for hub tiles.
class TileIcon extends StatelessWidget {
  final IconData icon;
  final Color? color;
  const TileIcon(this.icon, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    final box = AppScale.size(context, 38);
    return Container(
      width: box,
      height: box,
      decoration: BoxDecoration(color: c.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
      child: Icon(icon, color: c, size: box * 0.58),
    );
  }
}
