import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'wrap_text.dart';

/// A text field with its label above it instead of inside.
///
/// Material's floating label is one line and gets ellipsized when long (and
/// Bangla labels often are). Here the label is ordinary wrapping text, and
/// the hint, helper and error lines may wrap too.
class LabeledField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final int maxLines;
  final int? maxLength;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final bool autofocus;
  final TextInputType? keyboardType;

  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.maxLines = 1,
    this.maxLength,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.style,
    this.autofocus = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: WrapText(label, style: t.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        ),
        TextField(
          controller: controller,
          maxLines: maxLines,
          maxLength: maxLength,
          autofocus: autofocus,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          inputFormatters: inputFormatters,
          style: style,
          decoration: InputDecoration(
            hintText: hint,
            hintMaxLines: WrapText.maxLines,
            // The counter ("0/6") would sit beside the helper and squeeze it;
            // the helper is drawn below as normal wrapping text instead.
            counterText: helper != null ? '' : null,
            errorMaxLines: WrapText.maxLines,
          ),
        ),
        if (helper != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            child: WrapText(helper!, style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          ),
      ],
    );
  }
}
