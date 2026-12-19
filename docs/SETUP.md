# DailyDose — Setup

DailyDose needs a Firebase project. Each part has one job:
- **Firestore** holds the family's shared data.
- **Anonymous Auth** gives each phone an identity.
- **Cloud Messaging** delivers the pushes.
- **Two Cloud Functions** decide *when* to push.

Until steps 1–3 below are done, the app **closes immediately when opened**:
`lib/firebase_options.dart` is a placeholder that throws at launch.

Run every command from the project folder (`I:\Work\DailyDose`). The examples
use the project ID `dailydose-family`; if yours is different, use yours instead.

> **Setting it up in the website instead?** If the `firebase` command line is
> logged in to a different Google account, follow
> [FIREBASE_CONSOLE_SETUP.md](FIREBASE_CONSOLE_SETUP.md) instead of steps 1–5.

> **What's left for you** (signing key, pushes, iPhone) is in [FINISH_SETUP.md](FINISH_SETUP.md).

## Checklist

- [ ] 1. Firebase project exists
- [ ] 2. Anonymous sign-in and Firestore are turned on
- [ ] 3. App connected (`flutterfire configure`)
- [ ] 4. Security rules deployed
- [ ] 5. *(optional for now)* Blaze plan + Cloud Functions deployed
- [ ] 6. APK built
- [ ] 7. APK uploaded and installed on the phones
- [ ] 8. Config committed (I can do this)

## 1. Create the Firebase project

First check whether it already exists. An earlier attempt to create
`dailydose-family` from the command line was stopped partway, so it may have
been created anyway:

```powershell
firebase login:list
```
```powershell
firebase projects:list
```

- **`dailydose-family` is listed:** use it and go on to step 2.
- **It isn't listed:** open <https://console.firebase.google.com> and click
  **Add project**, then name it **DailyDose**. Google Analytics isn't needed.
  Write down the **project ID** the console shows (e.g. `dailydose-xxxxx`).

## 2. Turn on sign-in and the database

In the Firebase console, inside the project:

1. **Build → Authentication → Get started → Sign-in method → Anonymous**,
   then **Enable** and **Save**.
2. **Build → Firestore Database → Create database**.
   - Mode: **production mode**. The app's own rules replace the defaults in step 4.
   - Location: **`asia-south1` (Mumbai)** is closest to Bangladesh.
     It can't be changed later.

## 3. Connect the app

```powershell
dart pub global activate flutterfire_cli
```
```powershell
flutterfire configure --project=dailydose-family --platforms=android,ios
```

- If it asks for the Android package name, it is `com.dailydose.dailydose`.
- If it asks for the iOS bundle ID, it is `com.dailydose.dailydose`.

This overwrites `lib/firebase_options.dart` and writes
`android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`.
These files are client config, not secrets, and are safe to commit.

Check that it worked: `lib/firebase_options.dart` should now contain your
project ID and no longer say `PLACEHOLDER`.

**iOS only (skip for Android):** pushes need an APNs key.
1. In Apple Developer, go to **Keys** and create a key with
   *Apple Push Notifications service*.
2. Upload the key in Firebase under **Project settings → Cloud Messaging →
   Apple app configuration**.
3. In Xcode, add the **Push Notifications** capability to the Runner target.

## 4. Deploy the security rules

```powershell
firebase use dailydose-family
```
```powershell
firebase deploy --only firestore
```

This uploads `firestore.rules`, which only lets members of a family read or
write that family's data.

## 5. Turn on the pushes between phones (Cloud Functions)

The app works without this step: Mom's reminders ring on her phone and
everyone can open the app to see what she's marked. But **without it nobody
gets pushes** when she takes something or misses a dose.

1. In the Firebase console, click **Upgrade** and choose the **Blaze**
   (pay-as-you-go) plan. Cloud Functions require it. A single family stays
   far inside the free allowance (the missed-dose check runs 96 times a day).
   Set a small budget alert (e.g. $1) to be safe.
2. Deploy the functions:

```powershell
cd functions; npm install; cd ..
```
```powershell
firebase deploy --only functions
```

The first deploy can take a few minutes and may ask to enable some Google
Cloud APIs. Answer **yes**.

## 6. Build the APK

```powershell
powershell -ExecutionPolicy Bypass -File tool\build_apk.ps1
```

This runs `flutter build apk --release`, then copies the result to
`build\apk\DailyDose_<date>_<time>.apk` (e.g. `DailyDose_2026-12-17_02-23.apk`),
so every build you share has its own name. Add `-SkipBuild` to only rename
the last build.

It's signed with the debug key. That's fine for installing straight onto the
family's phones, but not for the Play Store, which needs its own signing key
(see [DEPLOYMENT.md](DEPLOYMENT.md)).

To try it on a phone connected by USB instead, run:

```powershell
flutter run --release
```

## 7. Share and install

1. Open the shared Google Drive folder in a browser and drag
   `app-release.apk` into it.
2. On each phone, open the APK from the Drive app. When Android asks, allow
   **Install unknown apps** for Drive, then tap **Install**.
3. If Play Protect warns about an unknown developer, tap
   **More details → Install anyway**. The warning appears because the app
   isn't from the Play Store.

## 8. Commit

Tell Claude it's done. The new Firebase config gets committed on a
`feature/firebase-setup` branch.

## Using it

1. **On Mom's phone:** choose *The patient* → *New family* → enter her
   name. Allow notifications, and on Android allow *Alarms & reminders*
   when asked (so reminders ring on time).
2. **Family → Invite** shows a 6-letter code.
3. **On each family member's phone:** choose *A family member* → *Join with
   code*.
4. Anyone can add medicines (Medicines → *Add medicine*) — Mom's phone
   picks them up and schedules her reminders automatically.
5. Mom taps **Taken / Ate** (or *Skip*). Everyone else gets a push. If an
   item isn't marked within the grace period (default 30 min, changeable
   under Family → Notifications), everyone — Mom included — gets a
   "hasn't taken…" alert.

A family member can also tap *Taken* on Mom's behalf (e.g. she told you on
the phone); the push then says "marked by <name>".

## App icon

The logo is the Day & Night mark: a teal moon around a coral sun.
`assets/icon/app_icon.png` (mark on black) and `assets/images/logo_mark.png`
(transparent) are the sources; the rest is made from them:

| File | Used for |
|---|---|
| `assets/icon/app_icon.png` | Launcher icon (iOS, older Android) |
| `assets/icon/app_icon_foreground.png` | Android adaptive icon (black background) |
| `assets/images/logo_mark.png` | Moon-and-sun mark inside the app (onboarding, Family footer) |
| `android/.../drawable-*/ic_notification.png` | White status-bar icon for notifications |
| `assets/icon/splash_logo.png`, `assets/icon/splash_android12.png` | Splash screen, made by `flutter_native_splash` (white on light phones, black on dark) |

App colours come from the logo too (`BrandColors` in `lib/app/theme/app_theme.dart`):
teal `#13998A` for medicines and the main colour, coral `#F97C62` for meals,
navy `#1B2A4A` for "Daily" in the wordmark.

After changing `app_icon.png` or `app_icon_foreground.png`, regenerate the
launcher icons:

```powershell
dart run flutter_launcher_icons
```

After changing the splash images, regenerate the splash screens:

```powershell
dart run flutter_native_splash:create
```

That tool also edits `ios/Runner.xcodeproj/project.pbxproj`, setting
`ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` to `AppIcon`.
Undo that change: the setting must stay `YES`.
