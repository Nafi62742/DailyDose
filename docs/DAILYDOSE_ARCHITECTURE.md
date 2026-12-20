# DailyDose — Architecture

Same structure and conventions as the earlier reminder app
([ARCHITECTURE.md](ARCHITECTURE.md)): GetX for state/DI/routing,
`app/ core/ data/ modules/ widgets/` layers, services registered with
`Get.putAsync` before `runApp`, one shell route with an `IndexedStack` of
four tabs. The big difference: **it is not offline-only.** The whole point
is that one phone's actions reach other phones, so shared data lives in
Firestore and pushes go through FCM + Cloud Functions.

## What lives where

| Data | Where | Why |
|---|---|---|
| Which family + role this phone has | `SharedPreferences` (`StorageService`) | Per-device |
| Family, members, medicines, meal times, daily logs | Firestore `families/{fid}/…` | Shared, live |
| Medicine/meal reminders | `flutter_local_notifications` on the **patient's** phone | Must ring offline |
| "Mom took / skipped / missed…" | FCM pushes from Cloud Functions | Cross-device |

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
- Each member doc stores `lang`; the Cloud Functions group recipients by
  language and send each group its own text (`functions/messages.js`).
  Local reminders are rebuilt in the new language when it changes.
- Default meal names are seeded in the family creator's language. Medicine
  and meal names are whatever the family typed — they aren't translated.

## Preferences (per phone)

Family → Preferences (`lib/modules/family/screens/preferences_view.dart`) holds everything a person sets for their own phone:

- **Theme colours:** five palettes shown as round swatches, like Remindly's theme picker (`AppPalette` in `lib/app/theme/app_palettes.dart`, stored as `theme_palette`). Each has a main colour (medicines, buttons) and a meal colour; `AppTheme.of(palette, brightness)` builds the theme.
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
| `StatusChip`, `SlotState.style`, `LogStatus.color` / `.label` | The one status colour and label mapping |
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

## The three notification paths

| Path | Who gets it | Trigger | Channel |
|---|---|---|---|
| Local reminder "Time for Metformin" | Patient only | Daily repeating `zonedSchedule` | `dose_reminders_v1` |
| Update "✅ Mom took Metformin" | Everyone except whoever marked it | `onLogWritten` Firestore trigger | `family_updates` |
| Alert "⚠️ Mom hasn't taken…" | Everyone, patient included | `checkMissed`, every 15 min | `family_updates` |

- `family_updates` is set on the server's Android payload *and* created by
  the app — keep the two in sync (`AppConstants.familyChannelId`).
- While the app is foregrounded the OS doesn't show FCM notifications, so
  `PushService` re-renders them through `NotificationService.showFamilyUpdate`.
- Android caches a channel's importance by id; bump the `_v1` suffix to
  change importance later.

## Key design decisions

- **Deterministic log ids** (`{date}_{type}_{refId}_{slotMinutes}`).
  Marking twice overwrites; the server's missed check is one `create()` that
  fails if any entry exists — idempotent across runs with no extra reads.
  Marking *Taken* after a *missed* alert overwrites it and the push says
  "(late)".
- **Patient's timezone is the family's clock.** The patient's phone writes
  `utcOffsetMinutes` to the family doc on each launch; every phone uses it
  (`TimeUtils.familyNow`) to decide what "today" is, and so does the server.
  A son in another country sees Mom's day, not his own.
- **Reminders follow the shared data.** `SessionController` on the patient's
  phone watches medicines and meals and rebuilds all local alarms (debounced)
  whenever anyone changes them.
- **History is built from logs only**, so past days show what happened, not
  today's medicine list projected backwards. Deleted medicines still appear
  on the days they were logged.
- **Anonymous auth + join codes.** No passwords for an elderly user. Codes
  use an alphabet without look-alikes so they're easy to read over a call.
  Security rules allow a phone to create its own member doc in a family it
  knows the id of; ids are only discoverable via the code.
- **Missed-check lookback (60 min).** The server only flags slots whose
  deadline passed within the last hour, and skips doses of a medicine added
  after that dose's time today — so adding a medicine mid-day doesn't
  produce a burst of stale "missed" alerts.

## Not done yet / ideas

- "Taken" action buttons on the reminder notification itself (needs a
  background isolate with Firebase init).
- Refill tracking (pill count, "running low" alert).
- Bangla text is only as good as a non-native first pass — have someone
  in the family read through `app_translations.dart`.
- Per-medicine start/end dates (courses like antibiotics).
- Timezones with DST changes between patient launches are approximate
  until the patient's phone next opens the app.
