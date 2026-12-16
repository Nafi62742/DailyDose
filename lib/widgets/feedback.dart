import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Centered icon + message (+ optional button) for an empty list.
class EmptyState extends StatelessWidget {
  final IconData? icon;
  final String message;
  final Widget? action;

  const EmptyState({super.key, required this.message, this.icon, this.action});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 56, color: t.colorScheme.onSurfaceVariant),
              const SizedBox(height: 12),
            ],
            Text(message, textAlign: TextAlign.center, style: t.textTheme.bodyLarge),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// A form's error line in the theme's error colour.
class FormError extends StatelessWidget {
  final String? message;
  const FormError(this.message, {super.key});

  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(message!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        );
}

/// A muted ⓘ line under a setting, explaining what it does.
class InfoNote extends StatelessWidget {
  final String text;
  const InfoNote(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final c = t.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline_rounded, size: 20, color: c),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: t.textTheme.bodyMedium?.copyWith(color: c)),
        ),
      ],
    );
  }
}

/// "Are you sure?" dialog with Cancel and a confirm button. Resolves to true
/// only when the person confirms.
Future<bool> confirmDialog({required String title, String? body, required String confirmLabel}) async {
  final ok = await Get.dialog<bool>(
    AlertDialog(
      scrollable: true,
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Get.back(result: false), child: Text('cancel'.tr)),
        FilledButton(onPressed: () => Get.back(result: true), child: Text(confirmLabel)),
      ],
    ),
  );
  return ok == true;
}
