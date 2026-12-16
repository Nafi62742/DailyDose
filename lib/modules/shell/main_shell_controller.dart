import 'package:get/get.dart';

class MainShellController extends GetxController {
  final tab = 0.obs;
  void changeTab(int i) => tab.value = i;
}
