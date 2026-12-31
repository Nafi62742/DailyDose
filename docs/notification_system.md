# Notifications

DailyDose shows two kinds of notification. Both are local: there is no push
server and no Firebase Cloud Messaging.

| | Reminders | Family alerts |
|---|---|---|
| Example | "Time for Metformin" | "✅ Mom took Metformin" |
| Who gets them | The patient's phone | Every member's phone with updates turned on |
| Scheduled by | `NotificationService.rescheduleAll` | `AlertRunner.check` |
| Android channel | `dose_reminders_v1` (max importance) | `family_updates` (high importance) |
| Works offline | Yes | No, it needs the family's latest entries |

The overall design is in [DAILYDOSE_ARCHITECTURE.md](DAILYDOSE_ARCHITECTURE.md).

## Reminders

Code: `lib/core/services/notification_service.dart` sets the alarms.
`lib/core/alerts/reminder_planner.dart` decides which ones, and is unit-tested.

- **When they are rebuilt:** all pending reminders are cancelled and scheduled
  again when medicines, meal times or the phone's language change
  (`SessionController`), and once a day by the background check on Android.
- **Medicines with no end date, and meals:** one alarm per time, repeating daily.
- **Courses with an end date:** one alarm per dose per day, for up to 21 days
  ahead. The daily rebuild moves that window forward.
- **Exact alarms:** the patient's phone asks for this permission. Without it,
  Android may deliver reminders late.
- **After a restart:** the boot receiver in `AndroidManifest.xml` restores them.
- **Turning them off:** Family → Preferences → Notifications, on the patient's phone.

### Repeats

If a medicine isn't marked, its reminder comes again 10 and 20 minutes later
(`ReminderPlanner.repeatAfter`). Meals don't repeat. These are one-time alarms set for the next 3
days, and each rebuild moves them forward. If the app isn't opened and the
background check doesn't run for 3 days, only the main reminder keeps coming.

- **Turning them off:** the "Repeat if not marked" switch, on the patient's phone.
- **Marked in the app or with the button:** the dose's remaining reminders are
  cancelled (`clearDose`).
- **Marked on another phone:** they are cancelled when this phone next sees the
  entry: at once if the app is open, otherwise at the next background check.
  A repeat can still arrive before that.

Cancelling a daily alarm cancels every day, so `clearDose` sets it again
starting tomorrow.

### The Taken / Ate and Later buttons

Code: `lib/core/alerts/reminder_actions.dart`. Android only for now: iOS needs a
notification category, which isn't set up.

The reminder carries its dose as JSON (`ReminderPayload`). Tapping the button
writes the same entry, and changes the pill count the same way, as the Today
screen. If the app is closed this runs in a background isolate. A dose tapped
after midnight is recorded on the day it was due (`ReminderPayload.dayFor`).

**Later (10 min)** shows the same reminder again after 10 minutes. It records
nothing, so the dose can still be flagged as missed.

## Family alerts

Code: `lib/core/alerts/`. `AlertPlanner` makes the decisions and has no Firebase
in it, so it is unit-tested. `AlertRunner` reads and writes Firestore and shows
the result.

| Alert | Who sees it |
|---|---|
| Taken / skipped | Everyone except the person who marked it |
| Missed | Everyone, the patient included |
| Running low | Everyone, once a day until refilled |

- **App open:** checked about two seconds after a change, and every minute.
- **App closed, Android:** a WorkManager task about every 15 minutes, when online.
  Android can delay it to save battery.
- **App closed, iPhone:** no background check, so no alerts.

### When a dose counts as missed

A dose is missed once its time plus the family's grace period (`Grace`: 15
minutes for medicines and 2 hours for meals, unless changed) has passed with no
entry. Rules in `AlertPlanner`:

- **Late-night doses:** an 11:45 PM dose with 30 minutes' grace is only missed
  after midnight. So early in the day phones check yesterday as well as today
  (`daysToCheck`), and the entry is saved on the day the dose was due.
- **Lookback:** deadlines more than 6 hours old are left alone.
- **Schedule changes:** a dose or meal is not flagged if its time was set after
  it had passed (added, moved or a course restarted), or if the medicine was
  stopped at that moment (`wasDue` on the models). This is kept per dose time
  (`timesSince`), so changing one dose doesn't hide another that was missed.
- **New families:** nothing from before the family was set up is flagged.
- **One entry:** a transaction writes it only if the slot is still empty, so
  several phones noticing at once don't duplicate it.

Each phone remembers what it has shown (`alerts_seen` in SharedPreferences,
kept for today and yesterday), so nothing is announced twice.

## Changing a channel's importance

Android remembers a channel's importance by its id. To change it, use a new id,
for example `dose_reminders_v2`.
