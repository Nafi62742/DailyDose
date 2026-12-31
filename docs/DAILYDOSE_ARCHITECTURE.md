# DailyDose — Architecture

Same structure and conventions as the earlier reminder app: GetX for state/DI/routing,
`app/ core/ data/ modules/ widgets/` layers, services registered with
`Get.putAsync` before `runApp`, one shell route with an `IndexedStack` of
four tabs. The big difference: **it is not offline-only.** The whole point
is that one phone's actions reach other phones, so shared data lives in
Firestore. **Everything runs on Firebase's free Spark plan**: there is no
server, and each phone works out family alerts itself.

## What lives where

| Data | Where | Why |
|---|---|---|
| Which family + role this phone has | `SharedPreferences` (`StorageService`) | Per-device |
| Family, members, medicines, meal times, daily logs | Firestore `families/{fid}/…` | Shared, live |
| Medicine/meal reminders | `flutter_local_notifications` on the **patient's** phone | Must ring offline |
| "Mom took / skipped / missed…", "running low" | Local notifications, worked out by each phone (`core/alerts/`) | Cross-device, no server |

Firestore layout is documented in `lib/data/repositories/firestore_paths.dart`.
As in the reminder app, there is one repository per data type:
`FamilyRepository` (family doc, join codes, members), `MedicineRepository`,
`MealRepository`, `LogRepository`. All are permanent singletons put in
`main()`; `SessionController` holds them for the tabs.

## Screens

```
modules/
├── onboarding/          role → create / join (language toggle on top)
├── shell/               SessionController (live family state) + AppNavBar shell
├── today/               checklist grouped Morning / Afternoon / Evening / Night
├── medicines/           list (Taking now / Stopped) → detail → add/edit form
├── history/             14-day list, All/Medicines/Meals filter → day detail
└── family/              hub (profile, Family, Settings groups)
    └── screens/         invite · members · meal times · notifications · language
```

Sub-screens reuse their tab's controller (already alive in the shell), so
only the medicine form and detail have bindings of their own. The medicine
detail reads the History tab's 14-day logs instead of running its own query.

## Marking by voice

The patient's Today screen has a **Speak** button (`voice_sheet.dart`).

- `VoiceInput` uses the phone's own speech service (`speech_to_text`), in the
  app's language. There is no AI service, key or cost. The phone may send the
  sound to Google or Apple; the app keeps none. **The privacy policy and Play's
  Data safety form must mention the microphone.**
- `matchVoice` finds the medicine or meal with word lists and similar-sounding
  names, in English and Bangla (মেটফরমিন finds Metformin). It is pure and
  unit-tested. New words go in its lists.
- Nothing is saved until the person taps a dose. Only due, late or missed doses
  are offered, so saying it twice can't mark the next one.

## Splash screen

`lib/modules/splash/`, modelled on VaultBook's. It plays on a fresh start only.

- **Launch screen:** the phone's own first picture, made by
  `flutter_native_splash` from `pubspec.yaml`: a round logo on one teal. The
  first Flutter frame looks the same, so nothing jumps.
- **`SplashScreen`** animates the logo and rolls the teal up into a header (1.6 s).
- **`SplashHost`** wraps the app in `GetMaterialApp.builder`. It builds the app
  behind the still splash, waits up to 0.5 s more for Today's data, then slides
  Today up like a card. Onboarding fades in instead. With the phone's "reduce
  motion" setting, a still splash shows briefly and fades.
- **Colours are fixed**, because the launch screen can't follow the palette. To
  change the teal, edit `SplashColors.launch` and `pubspec.yaml`, then run
  `dart run flutter_native_splash:create`.

## Localization (English + Bangla)

- GetX translations: every string is a key in
  `lib/app/translations/app_translations.dart` (`'key'.tr`,
  `'key'.trParams({...})`). `test/translations_test.dart` fails if a key
  or `@placeholder` exists in one language but not the other.
- `L10n.n()` / `L10n.tr()` write numbers in Bangla digits (৫/৭) when the
  phone is in Bangla; dates and times use intl's `bn` locale.
- The language is **per phone** (`LanguageService`, saved in prefs,
  defaulting to the phone's language), switchable on the onboarding screen
  and under Family → Preferences.
- Family alerts are built on each phone, so they're always in that phone's
  language. Local reminders are rebuilt in the new language when it changes.
- Default meal names are seeded in the family creator's language. Medicine
  and meal names are whatever the family typed — they aren't translated.

## Preferences (per phone)

Family → Preferences (`lib/modules/family/screens/preferences_view.dart`) holds everything a person sets for their own phone:

- **Theme colours:** five palettes shown as round swatches, like Remindly's theme picker (`AppPalette` in `lib/app/theme/app_palettes.dart`, stored as `theme_palette`). Each has a main colour (medicines, buttons) and a meal colour; `AppTheme.of(palette, brightness)` builds the theme.
  - Badges, chips and the nav capsule use soft *tonal spot* containers: mint for medicines, peach for meals. The one big card per screen (Today's progress, the Family profile) uses `AppColors.hero`, the brand colour itself in light mode and a deep shade of it in dark mode.
  - Light mode puts white cards on a lightly tinted page; dark mode lifts cards one step above the page.
  - Dose states (`AppColors.taken / skipped / missed / late`) have separate light and dark values. Read them with `AppColors.of(context)`.
  - High contrast: `AppTheme` pushes every text colour (accent, secondary text, status words, badge icons, button labels) darker in light mode or lighter in dark mode until it reaches 7:1 (WCAG AAA) on the page and on cards. Outlines reach 4.5:1, and cards have a thin edge.
  - `test/theme_contrast_test.dart` checks those levels for every palette in light and dark.
- **Light or dark:** same as phone, light or dark (`ThemeService`, stored as `theme_mode`; `GetMaterialApp.themeMode` in `main.dart`).
- **Text size:** with a live preview (`TextSizeService`).
- **Language:** English or Bangla (`LanguageService`).
- **Notifications:** a link to its own screen, because it also holds the family-wide "missed" delay.

A new per-phone setting goes here: a service with an `Rx` value and a `StorageService` key, plus a section on this screen.

## Text size

All text is scaled in one place, `GetMaterialApp.builder` in `main.dart`, using
`AppScale.scaler` (`lib/core/utils/app_scale.dart`). The scale is the product of
three factors:

| Factor | Range |
|---|---|
| Phone's font-size setting | clamped to 0.85×–1.6× |
| Screen size (shortest side ÷ 390dp) | 0.9× on small phones, up to 1.2× on tablets |
| **Family → Preferences → Text size** (saved per phone) | Small 0.95×, Normal 1.08×, Large 1.22×, Extra large 1.38× |

The total is clamped to 0.8×–2.0×.

The theme (`app_theme.dart`) defines the base type scale and component sizes.
Boxes that hold or sit beside text (nav bar, progress ring, icon tiles,
avatars) use `AppScale.size(context, base)`, so they grow with the text but
more slowly.

Layouts that switch at big sizes:
- Taken / Skip stack vertically when they don't fit side by side.
- Nav bar tabs that aren't selected hide their labels above 1.45×.
- The History filter drops its icons above 1.25×.

`test/text_scaling_test.dart` renders the busiest widgets on a 360dp phone at
every size up to 2×, in both languages, and fails on any overflow. Extend it
when adding a dense layout.

## Invite QR code

- **Invite screen** (Family → Invite, also "Add a family member" on Members) shows the 6-letter code and a QR of `dailydose://join/<CODE>` (`lib/core/utils/join_code.dart`).
- **Join form** (onboarding → "Join with code") has a "Scan QR code" button. It opens `AppRoutes.scanCode` (`lib/modules/scan/scan_code_view.dart`, `mobile_scanner`), which returns the code and fills the field. The scanner also accepts a QR holding only the code. Typing the code still works.
- Camera permission: Android gets it from `mobile_scanner`'s manifest; iOS has `NSCameraUsageDescription` in `Info.plist`. If the camera is refused, the screen says so and offers to type the code.

## Shared widgets (`lib/widgets/`)

Screens are built from these instead of their own copies:

| Widget | What it is |
|---|---|
| `InfoCard` | Tappable card: leading badge, title, subtitles, extra content, chevron. Used for medicine cards, History day cards, onboarding role cards and the Family profile |
| `IconAvatar` (`.medicine`, `.meal`, `.forType`), `InitialAvatar` | Round icon badges, and a person's first letter |
| `StatusChip`, `SlotState.style`, `LogStatus.color(context)` / `.label` | The one status colour and label mapping |
| `DoseActions` | Taken / Skip buttons that stack when they don't fit |
| `SlotTile` | One dose or meal (Today, day page) |
| `SectionHeader`, `TileGroup`, `TileIcon`, `NavTile` | Section titles and settings-style groups |
| `ChoiceSegments` | Segmented choice that becomes wrapping chips at large text |
| `LabeledField` | Text field with its label above, so the label can wrap |
| `EmptyState`, `FormError`, `InfoNote`, `confirmDialog` | Empty lists, form errors, ⓘ notes, "are you sure?" |
| `pageAppBar` | App bar that grows to fit a wrapping title |
| `WrapText` | Text that overrides one-line/ellipsis defaults (chips, nav labels) |
| `AppNavBar`, `LogoMark`, `Wordmark`, `LanguageOptions` / `LanguageToggle` | Nav bar, logo, language pickers |

## Text is never cut off

Every text wraps. Nothing in the app may be ellipsized, faded or clipped:
- **Material defaults that cut text are overridden:** app bar titles go
  through `pageAppBar`, and chip and nav labels use `WrapText`.
- **Field labels sit above the field** in `LabeledField`, because Material's
  floating label is one line.
- **Boxes that hold text have a minimum size, not a fixed one,** so they grow.
- **Dialogs are scrollable.**

`test/screens_test.dart` checks this. It opens every screen and onboarding
step on a 360dp phone at five text sizes up to 2×, in both languages, with
long names. Firebase is replaced by in-memory fakes. The test fails on any
overflow, and on any `RenderParagraph` that exceeded its line limit. Add new
screens to it.

## Navigation bar

`widgets/app_nav_bar.dart` — a floating, rounded bar (76 dp tall, large
touch targets). All tabs are the same width. The selected tab shows a tinted
capsule behind its icon and a bold label under it. Labels stay on one line
and shrink to fit instead of wrapping. Today shows a red badge
counting late or missed items. Taps give a light haptic.

## Notifications

More detail: [notification_system.md](notification_system.md).

| Path | Who gets it | Trigger | Channel |
|---|---|---|---|
| Reminder "Time for Metformin", with **Taken / Ate** and **Later** buttons; repeats after 10 and 20 minutes if not marked | Patient only | Local alarms (`zonedSchedule`) | `dose_reminders_v1` |
| "✅ Mom took Metformin" | Everyone except whoever marked it | Each phone sees the new entry | `family_updates` |
| "⚠️ Mom hasn't taken…" | Everyone, patient included | Each phone checks the schedule | `family_updates` |
| "💊 Metformin is running low" | Everyone, once a day until refilled | Each phone checks pill counts | `family_updates` |

**How alerts work without a server** (`lib/core/alerts/`):

- `AlertPlanner` (pure, unit-tested) decides what's missed and what's new
  for this phone. `AlertRunner` reads Firestore, records missed entries, and
  shows the notifications. Shown alerts are remembered per phone
  (`StorageKeys.alertsSeen`) so nothing is announced twice.
- **App open:** `SessionController` listens to today's entries and checks
  within seconds of a change, plus once a minute.
- **App closed (Android):** `BackgroundAlerts` runs a WorkManager task about
  every 15 minutes. Android may stretch that when the phone is idle, so an
  alert can arrive 15–30 minutes late. On the patient's phone the same task
  rebuilds the reminders once a day.
- **iPhone:** no timed background work, so family alerts only come while the
  app is open or recently used.
- Missed entries are written in a transaction (only if the slot has no
  entry), so when several phones notice at once, one entry and one alert
  result. `byUid: "system"` marks them.
- Free-plan budget: each background check reads roughly 20 documents. Four
  phones checking every 15 minutes is about 8,000 reads a day, against
  50,000 free.

**The Taken / Ate button** (`reminder_actions.dart`): the reminder carries
the dose in its payload. Tapping the button runs in a background isolate if
the app is closed, writes the same entry and pill count change as the Today
screen, and shows a short "marked as taken" note. Offline, Firestore keeps
the write and sends it later.

- Android caches a channel's importance by id; bump the `_v1` suffix to
  change importance later.

## Key design decisions

- **Deterministic log ids** (`{date}_{type}_{refId}_{slotMinutes}`).
  Marking twice overwrites; the missed check writes only if the slot has no
  entry. Marking *Taken* after a *missed* alert overwrites it and the alert
  says "(late)".
- **Patient's timezone is the family's clock.** The patient's phone writes
  its real timezone (`timeZone`, e.g. `Asia/Dhaka`, via `flutter_timezone`)
  and `utcOffsetMinutes` (fallback) to the family doc on each launch; every
  phone uses it (`FamilyModel.now`) to decide what "today" is. Real zones
  follow daylight saving, so reminders keep their clock time. A son in
  another country sees Mom's day, not his own.
- **Medicine courses.** Optional `startDate` / `endDate` (`yyyy-MM-dd`).
  `MedicineModel.runsOn` decides whether doses are due on a day; finished
  courses move to Stopped. Open-ended medicines use one repeating alarm per
  time; courses get one alarm per day for the next 21 days, rebuilt daily.
- **"As needed" medicines** (`asNeeded`, `minGapMinutes`) have no times, so no
  reminders and nothing to miss. Each dose is an entry with `takenAt`, the
  moment on the phone's clock; the gap is counted from it
  (`AsNeededState`), as `at` can be hours late after being offline. Too soon
  gives a warning but can still be recorded, so the list shows what was really
  taken. These doses don't count towards the taken percentage.
- **Pill counts.** Optional `stock` and `perDose`. Marking taken / undoing
  changes `stock` with `FieldValue.increment` in the same batch as the
  entry (batches queue offline; transactions don't). "Running low" is about
  3 days' worth (`MedicineModel.lowDays`). Editing a medicine only writes
  `stock` if the person changed it, so doses taken meanwhile still count.
- **Reminders follow the shared data.** `SessionController` on the patient's
  phone watches medicines and meals and rebuilds all local alarms (debounced)
  whenever anyone changes them.
- **History is built from logs only**, so past days show what happened, not
  today's medicine list projected backwards. Deleted medicines still appear
  on the days they were logged.
- **Anonymous auth + join codes.** No passwords for an elderly user. Codes
  use an alphabet without look-alikes so they're easy to read over a call.
  Security rules allow a phone to create its own member doc only with the
  family's current code in it (`code`).
- **Missed-check lookback (6 hours).** Phones only flag slots whose deadline
  passed in the last 6 hours (long enough for a delayed background check to
  catch up), and skip doses and meals whose time was only set, or resumed, after
  it had passed (`wasDue`) — so changing the schedule mid-day doesn't produce
  false alerts. A dose that stayed as it was is still flagged. Early in
  the day they check yesterday too, because a late-night dose's grace period
  ends after midnight (`AlertPlanner.daysToCheck`).
- **Last night's doses.** After midnight, Today shows yesterday's late unmarked
  doses under "Last night" (`lastNightSlots` in `schedule_builder.dart`). Marking one
  saves it on yesterday. Yesterday can also be corrected from History.
- **Deleting a family.** Family → Delete, for the patient or whoever created
  the family (`createdBy`), after typing the family code. There is no server,
  so the phone deletes the medicines, meals and entries in pages, then the
  members, join code and family in one batch (`FamilyRepository.deleteFamily`).
  If it is interrupted, the family is still there and it can be run again.
  Other phones find the join code gone, cancel their reminders and go back to
  the start. `firestore.rules` (`canDelete`) enforces who may do this, so the
  rules must be deployed with the app.
- **Removing a member / new code.** For the patient or whoever created the
  family (`canDelete` in the rules). Removing someone also changes the code,
  in the same batch (`FamilyRepository.changeCode`), as they know the old one.
  A phone that finds it is no longer a member (`isOut`, asked of the server)
  cancels its reminders and goes back to the start. This also covers a
  restored phone, whose new anonymous account isn't a member; Android backup
  is off for the same reason.
- **Saving offline.** Firestore keeps a write and sends it later, but its
  future only completes then. Screens that close after saving wait at most 3
  seconds (`savedOrQueued`).
- **Opens offline.** If sign-in fails at startup, the app still opens;
  creating or joining a family signs in first, or says there's no internet.

## Not done yet / ideas

- Bangla text is only as good as a non-native first pass — have someone
  in the family read through `app_translations.dart`.
- Family alerts on iPhone are limited to when the app is open (see above).
