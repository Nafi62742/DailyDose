import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/app_scale.dart';
import '../../../core/utils/schedule_builder.dart';
import '../../../core/utils/time_utils.dart';
import '../../../widgets/page_app_bar.dart';
import '../../../widgets/section_header.dart';
import '../family_controller.dart';

class MealTimesView extends GetView<FamilyController> {
  const MealTimesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: pageAppBar(context, 'fam_meal_times'.tr),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => controller.editMeal(context, null),
        icon: const Icon(Icons.add),
        label: Text('fam_add_meal'.tr),
      ),
      body: Obx(() {
        final meals = controller.s.meals;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          children: [
            for (final section in DaySection.values)
              if (meals.any((m) => DaySection.of(m.timeMinutes) == section)) ...[
                SectionHeader(section.key.tr, icon: sectionIcons[section]),
                TileGroup(
                  children: [
                    for (final meal in meals.where((m) => DaySection.of(m.timeMinutes) == section))
                      ListTile(
                        leading: AppScale.lead(context, const TileIcon(Icons.restaurant_rounded)),
                        title: Text(meal.name),
                        trailing: Text(
                          TimeUtils.format(meal.timeMinutes),
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        onTap: () => controller.editMeal(context, meal),
                      ),
                  ],
                ),
              ],
          ],
        );
      }),
    );
  }
}
