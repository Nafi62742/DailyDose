import 'package:flutter/material.dart';

import '../core/utils/app_scale.dart';
import '../data/models/log_model.dart';

/// Round icon badge. Medicines are mint (primary container), meals peach
/// (tertiary container), like the pill and spoon in the logo. Grows with the text size.
class IconAvatar extends StatelessWidget {
  final IconData icon;
  final Color background;
  final Color foreground;
  final double radius;

  const IconAvatar({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.radius = 22,
  });

  factory IconAvatar.medicine(BuildContext context, {double radius = 22}) {
    final cs = Theme.of(context).colorScheme;
    return IconAvatar(
      icon: Icons.medication_rounded,
      background: cs.primaryContainer,
      foreground: cs.onPrimaryContainer,
      radius: radius,
    );
  }

  factory IconAvatar.meal(BuildContext context, {double radius = 22}) {
    final cs = Theme.of(context).colorScheme;
    return IconAvatar(
      icon: Icons.restaurant_rounded,
      background: cs.tertiaryContainer,
      foreground: cs.onTertiaryContainer,
      radius: radius,
    );
  }

  factory IconAvatar.forType(BuildContext context, LogType type, {double radius = 22}) =>
      type == LogType.meal ? IconAvatar.meal(context, radius: radius) : IconAvatar.medicine(context, radius: radius);

  /// The avatar's on-screen radius at the current text size.
  static double scaledRadius(BuildContext context, [double radius = 22]) => AppScale.size(context, radius);

  @override
  Widget build(BuildContext context) {
    final r = scaledRadius(context, radius);
    return CircleAvatar(
      radius: r,
      backgroundColor: background,
      child: Icon(icon, color: foreground, size: r * 1.05),
    );
  }
}

/// A person's first letter in a circle (Family profile, Members list).
class InitialAvatar extends StatelessWidget {
  final String name;
  final double radius;
  final Color? background;
  final Color? foreground;

  const InitialAvatar(this.name, {super.key, this.radius = 20, this.background, this.foreground});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = AppScale.size(context, radius);
    final letter = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();
    return CircleAvatar(
      radius: r,
      backgroundColor: background ?? t.colorScheme.primaryContainer,
      // FittedBox: a wide letter never spills out of the circle.
      child: Padding(
        padding: EdgeInsets.all(r * 0.3),
        child: FittedBox(
          child: Text(
            letter,
            style: t.textTheme.titleLarge?.copyWith(color: foreground ?? t.colorScheme.onPrimaryContainer),
          ),
        ),
      ),
    );
  }
}
