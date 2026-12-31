import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../widgets/labeled_field.dart';

/// Says what deleting the family does. Its button only works once the family
/// [code] is typed, so it can't happen by a stray tap. It stays open while
/// deleting, and shows what went wrong so it can be tried again.
class DeleteFamilyDialog extends StatefulWidget {
  final String code;

  /// Returns what went wrong, or null when it worked.
  final Future<String?> Function() onDelete;

  const DeleteFamilyDialog({super.key, required this.code, required this.onDelete});

  @override
  State<DeleteFamilyDialog> createState() => _DeleteFamilyDialogState();
}

class _DeleteFamilyDialogState extends State<DeleteFamilyDialog> {
  final _typed = TextEditingController();
  bool _busy = false;
  String? _error;

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.onDelete();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      scrollable: true,
      title: Text('fam_delete_title'.tr),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('fam_delete_body'.tr),
          const SizedBox(height: 16),
          LabeledField(
            label: 'fam_delete_type'.trParams({'code': widget.code}),
            controller: _typed,
            textCapitalization: TextCapitalization.characters,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ],
      ),
      actions: [
        // Not Get.back(): while a snackbar is showing, that closes the snackbar.
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(), child: Text('cancel'.tr)),
        ValueListenableBuilder(
          valueListenable: _typed,
          builder: (_, typed, _) => FilledButton(
            onPressed: !_busy && typed.text.trim().toUpperCase() == widget.code ? _delete : null,
            child: _busy
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text('fam_delete_btn'.tr),
          ),
        ),
      ],
    ),
  );
}
