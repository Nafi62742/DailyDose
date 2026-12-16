import 'package:flutter/widgets.dart';

/// Text that always wraps onto more lines and is never cut off.
///
/// Some Material widgets (chips, segmented buttons, app bars, nav labels,
/// text field labels) set a one-line, ellipsis or fade default for their
/// text. A plain `Text` inherits that. This widget overrides it: soft wrap
/// on, overflow visible, and a line limit high enough to never be hit.
/// Rule for the app: no label may be clipped, ellipsized or faded.
class WrapText extends StatelessWidget {
  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;

  const WrapText(this.data, {super.key, this.style, this.textAlign});

  /// High enough for any label at 2× text on a small phone.
  static const maxLines = 8;

  @override
  Widget build(BuildContext context) => Text(
    data,
    style: style,
    textAlign: textAlign,
    softWrap: true,
    maxLines: maxLines,
    overflow: TextOverflow.visible,
  );
}
