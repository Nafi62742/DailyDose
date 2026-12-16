import 'package:flutter/material.dart';

import '../core/utils/app_scale.dart';
import 'wrap_text.dart';

class Choice<T> {
  final T value;
  final String label;
  final IconData? icon;
  const Choice(this.value, this.label, {this.icon});
}

/// Pick one of a few options. A segmented button while the labels fit; at
/// large text sizes (or on a narrow screen) it becomes a wrapping row of
/// chips, so a long Bangla label never gets cut off.
class ChoiceSegments<T> extends StatelessWidget {
  final List<Choice<T>> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  const ChoiceSegments({super.key, required this.choices, required this.selected, required this.onChanged});

  /// Rough width each segment needs at 1× text, icon included.
  static const _perSegment = 110.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = AppScale.of(context);
      final fits = box.maxWidth / scale >= choices.length * _perSegment;
      if (fits) {
        return SegmentedButton<T>(
          showSelectedIcon: false,
          segments: [
            for (final c in choices)
              ButtonSegment(
                value: c.value,
                label: WrapText(c.label, textAlign: TextAlign.center),
                icon: c.icon == null ? null : Icon(c.icon),
              ),
          ],
          selected: {selected},
          onSelectionChanged: (s) => onChanged(s.first),
        );
      }
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final c in choices)
            ChoiceChip(
              avatar: c.icon == null ? null : Icon(c.icon),
              label: WrapText(c.label),
              selected: c.value == selected,
              showCheckmark: false,
              onSelected: (_) => onChanged(c.value),
            ),
        ],
      );
    },
  );
}
