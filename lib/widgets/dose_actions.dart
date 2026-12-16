import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/utils/app_scale.dart';

/// The big "Taken / Ate" + "Skip" pair. Side by side while both labels fit;
/// stacked full-width at large text sizes or on narrow phones.
class DoseActions extends StatelessWidget {
  final bool meal;
  final VoidCallback? onTaken;
  final VoidCallback? onSkip;

  const DoseActions({super.key, this.meal = false, required this.onTaken, required this.onSkip});

  /// Width (at 1× text) below which the buttons stack.
  static const _minRowWidth = 215.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final taken = FilledButton.icon(
        onPressed: onTaken,
        icon: const Icon(Icons.check_rounded),
        label: Text(meal ? 'btn_ate'.tr : 'btn_taken'.tr),
      );
      final skip = OutlinedButton(onPressed: onSkip, child: Text('btn_skip'.tr));
      final roomy = box.maxWidth / AppScale.of(context) >= _minRowWidth;
      return roomy
          ? Row(
              children: [
                Expanded(child: taken),
                const SizedBox(width: 8),
                skip,
              ],
            )
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [taken, const SizedBox(height: 8), skip]);
    },
  );
}
