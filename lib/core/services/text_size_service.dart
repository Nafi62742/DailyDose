import 'package:get/get.dart';

import '../utils/app_scale.dart';
import 'storage_service.dart';

/// Holds this phone's Text size choice. The app rebuilds its text scale
/// whenever [option] changes (see the builder in main.dart).
class TextSizeService extends GetxService {
  final _storage = Get.find<StorageService>();

  late final option = TextSizeOption.parse(_storage.textSize).obs;

  Future<void> change(TextSizeOption o) async {
    option.value = o;
    await _storage.setTextSize(o.name);
  }
}
