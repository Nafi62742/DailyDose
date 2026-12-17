import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/utils/app_scale.dart';
import '../../core/utils/join_code.dart';
import '../../widgets/page_app_bar.dart';
import '../../widgets/wrap_text.dart';

/// Camera screen that reads a family invite QR code.
///
/// Closes with the 6-letter code as its result (`Get.back(result: code)`), or
/// with null when the person goes back.
class ScanCodeView extends StatefulWidget {
  const ScanCodeView({super.key});

  @override
  State<ScanCodeView> createState() => _ScanCodeViewState();
}

class _ScanCodeViewState extends State<ScanCodeView> {
  final _camera = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _done = false;
  bool _wrongCode = false;

  void _onDetect(BarcodeCapture capture) {
    if (_done) return;
    for (final barcode in capture.barcodes) {
      final code = JoinCode.parse(barcode.rawValue);
      if (code != null) {
        _done = true;
        Get.back(result: code);
        return;
      }
    }
    if (!_wrongCode) setState(() => _wrongCode = true);
  }

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final box = AppScale.size(context, 240).clamp(200.0, 300.0);
    return Scaffold(
      appBar: pageAppBar(
        context,
        'scan_title'.tr,
        actions: [
          IconButton(
            tooltip: 'scan_torch'.tr,
            onPressed: _camera.toggleTorch,
            icon: const Icon(Icons.flashlight_on_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _camera,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) => _CameraError(error),
                ),
                // Frame that shows where to hold the code.
                IgnorePointer(
                  child: Center(
                    child: Container(
                      width: box,
                      height: box,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.white, width: 4),
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: WrapText(
              _wrongCode ? 'scan_wrong_code'.tr : 'scan_hint'.tr,
              textAlign: TextAlign.center,
              style: t.textTheme.bodyLarge?.copyWith(color: _wrongCode ? t.colorScheme.error : null),
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError(this.error);
  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: t.colorScheme.surface,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.no_photography_rounded, size: AppScale.size(context, 48), color: t.colorScheme.error),
              const SizedBox(height: 12),
              WrapText(
                denied ? 'scan_no_permission'.tr : 'scan_no_camera'.tr,
                textAlign: TextAlign.center,
                style: t.textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: Get.back, child: WrapText('scan_type_instead'.tr)),
            ],
          ),
        ),
      ),
    );
  }
}
