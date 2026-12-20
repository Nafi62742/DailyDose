import 'package:flutter/material.dart';

import '../core/utils/app_scale.dart';

/// The app's standard tappable card: leading badge, a title, optional
/// subtitle lines, optional extra content below them, and a trailing widget
/// (a chevron by default when tappable). Used for medicine cards, History
/// day cards, onboarding role cards and the Family profile card.
///
/// The text column takes the remaining width and wraps, so nothing overflows
/// at large text sizes.
class InfoCard extends StatelessWidget {
  final Widget? leading;
  final String title;
  final TextStyle? titleStyle;
  final List<String> subtitles;
  final TextStyle? subtitleStyle;
  final Widget? below;
  final Widget? trailing;
  final Color? color;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  const InfoCard({
    super.key,
    required this.title,
    this.leading,
    this.titleStyle,
    this.subtitles = const [],
    this.subtitleStyle,
    this.below,
    this.trailing,
    this.color,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 8, 14),
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final trail = trailing ?? (onTap != null ? const Icon(Icons.chevron_right) : null);
    // Big text: the badge goes above the title so the text keeps the width.
    final stacked = AppScale.stackRows(context);
    final content = Padding(
      padding: padding,
      child: Row(
        children: [
          if (leading != null && !stacked) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (leading != null && stacked) ...[leading!, const SizedBox(height: 8)],
                Text(title, style: titleStyle ?? t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                for (final s in subtitles)
                  if (s.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        s,
                        style: subtitleStyle ?? t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant),
                      ),
                    ),
                if (below != null) ...[const SizedBox(height: 8), below!],
              ],
            ),
          ),
          if (trail != null) ...[const SizedBox(width: 8), trail],
        ],
      ),
    );
    return Card(
      color: color ?? t.colorScheme.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
