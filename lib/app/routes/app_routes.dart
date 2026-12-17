abstract class AppRoutes {
  static const onboarding = '/onboarding';
  static const main = '/main';

  // Medicines tab
  static const medicineForm = '/medicine-form';
  static const medicineDetail = '/medicine'; // arguments: medicine id

  // History tab
  static const dayDetail = '/day'; // arguments: dateKey

  // Family tab sub-screens
  static const invite = '/family/invite';
  static const members = '/family/members';
  static const mealTimes = '/family/meals';
  static const notifications = '/family/notifications';
  static const language = '/family/language';
  static const textSize = '/family/text-size';

  // Camera screen that reads a family invite QR; returns the code.
  static const scanCode = '/scan-code';
}
