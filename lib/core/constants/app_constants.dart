class AppConstants {
  static const appName = 'DailyDose';

  /// Minutes after its time before a medicine or meal counts as missed and
  /// everyone is alerted, until the family chooses otherwise (see Grace).
  static const medicineGraceMinutes = 15;
  static const mealGraceMinutes = 120;

  /// Android notification channels.
  static const reminderChannelId = 'dose_reminders_v1';
  static const reminderChannelName = 'Medicine & meal reminders';
  static const familyChannelId = 'family_updates';
  static const familyChannelName = 'Family updates';
}

/// SharedPreferences keys. Only device-local state lives here; everything
/// shared with the family lives in Firestore.
class StorageKeys {
  static const familyId = 'family_id';
  static const memberName = 'member_name';
  static const role = 'member_role';
  static const remindersEnabled = 'reminders_enabled';
  static const language = 'language';
  static const textSize = 'text_size';
  static const themeMode = 'theme_mode';
  static const palette = 'theme_palette';

  /// Family alerts this phone has already shown (`logId:status`).
  static const alertsSeen = 'alerts_seen';

  /// Day (`yyyy-MM-dd`) the patient's reminders were last rebuilt.
  static const remindersDay = 'reminders_day';

  /// Whether a medicine rings again when it isn't marked.
  static const repeatReminders = 'repeat_reminders';

  /// Doses put off with "Later" (see Snooze).
  static const snoozes = 'snoozes';

  /// Log ids of marked doses whose reminders were already stopped.
  static const clearedDoses = 'cleared_doses';

  /// This family's code, to tell whether the family was deleted.
  static const joinCode = 'join_code';
}

/// Firestore collection names.
class Col {
  static const families = 'families';
  static const joinCodes = 'joinCodes';
  static const members = 'members';
  static const medicines = 'medicines';
  static const meals = 'meals';
  static const logs = 'logs';
}
