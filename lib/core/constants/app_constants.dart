class AppConstants {
  static const appName = 'DailyDose';

  /// Minutes after a scheduled time before an item counts as "late"
  /// in the UI. The server uses the family's own `graceMinutes` to decide
  /// when to send a "missed" alert.
  static const defaultGraceMinutes = 30;

  /// Android notification channels. `family_updates` must match the
  /// `channelId` the Cloud Functions put on outgoing pushes.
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
