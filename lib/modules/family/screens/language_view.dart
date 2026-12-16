import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../widgets/page_app_bar.dart';
import '../../../widgets/language_picker.dart';
import '../../../widgets/section_header.dart';

class LanguageView extends StatelessWidget {
  const LanguageView({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: pageAppBar(context, 'fam_language'.tr),
    body: const Padding(
      padding: EdgeInsets.all(16),
      child: TileGroup(children: [LanguageOptions()]),
    ),
  );
}
