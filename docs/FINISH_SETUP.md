# Finish setting up DailyDose

These steps are what Claude can't do for you: they need your own password, your
Google Play account, or a Mac. Everything else is already done in the code.

**DailyDose runs on Firebase's free Spark plan.** No billing account, no Cloud
Functions: each phone checks for family alerts itself (see
`docs/DAILYDOSE_ARCHITECTURE.md`). The only cost is Google Play's one-time
developer fee, if you publish there.

| # | Step | Why | Time |
|---|---|---|---|
| 1 | Make your release signing key | Needed for the Play Store, and so updates install over the old app | 5 min |
| 2 | Publish on Google Play | So the family installs and updates from the Play Store | 1–2 hours, then Google's review |
| 3 | *(only if someone uses an iPhone)* Add the iOS app | The iPhone build can't start without it | 30 min, needs a Mac |

Already done for you: Android build-tools upgraded for Flutter 3.50, release
signing wired in (it waits for your key), family alerts working without a
server.

---

## 1. Make your release signing key

Until you do this, APKs are signed with a temporary "debug" key. They install and
work, but the Play Store refuses them.

1. Make a folder for the key **outside the project**, for example
   `C:\Users\YourName\keys`, and create the key there (Java is already installed):

   ```powershell
   keytool -genkeypair -v -keystore C:\Users\YourName\keys\dailydose-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dailydose
   ```

   It asks for a password (twice) and your name/city; any values are fine.
2. Copy `android\key.properties.example` to `android\key.properties` and fill it
   in with the path and the password you just chose. Git ignores this file.
3. **Back up** `dailydose-upload.jks` and the password somewhere safe (a password
   manager, a USB stick). If you lose it you can never update the app on the Play
   Store.
4. Tell Claude "make an apk": the next build is signed with your key.

> **Heads-up:** the first APK with your key can't install over a debug-signed
> one. Uninstall DailyDose on each phone first, then install the new APK and
> join the family again (scan the QR on Family → Invite). Medicines, meals and
> history are kept, because they live in Firebase. Each phone joins as a new
> member, so its old entry may still be listed under Family → Members.

## 2. Publish on Google Play

1. Make a developer account at [play.google.com/console](https://play.google.com/console)
   (a one-time fee, paid by you).
2. Do step 1 above first: Google Play only accepts apps signed with your own key.
3. Build the upload file (Play wants an App Bundle, not an APK):

   ```powershell
   flutter build appbundle --release
   ```

   It's written to `build\app\outputs\bundle\release\app-release.aab`.
4. In Play Console, create the app and fill in what it asks for. For DailyDose:
   - **Privacy policy:** required, because the app stores names and medicine
     information. It needs a public web page; Claude can write the text for you.
   - **Data safety:** the app collects names (and the medicine, meal and dose
     records the family enters) to make the app work. It stores them in
     Firebase, sends them encrypted, shares them only within the family, and
     sells nothing. Nothing is collected for ads or analytics.
   - **Health apps declaration:** it's a medication reminder and tracker for a
     family; it gives no medical advice.
   - **Exact alarms:** if Play asks why the app uses `SCHEDULE_EXACT_ALARM`,
     the answer is that medicine reminders must ring at the prescribed time.
5. New personal developer accounts usually have to run a **closed test** with a
   group of testers for about two weeks before the app can go public. Play
   Console shows the current rule; family and friends can be the testers.
6. Before each new upload, raise the `version:` line in `pubspec.yaml` (for
   example `0.1.0+1` → `0.1.1+2`). Play refuses a build number it has seen.

## 3. (Only for iPhones) Add the iOS app

Skip this if everyone uses Android.

1. In the Firebase console: **Project settings → Add app → iOS**, bundle ID
   `com.dailydose.dailydose`. Download `GoogleService-Info.plist` and put it in
   `ios\Runner\`.
2. Tell Claude it's there, so it can fill in the iOS part of
   `lib/firebase_options.dart`.
3. Build and install from a Mac with Xcode (`flutter build ios`).

> On iPhone, family alerts only arrive while DailyDose is open or recently
> used: iOS doesn't let apps check in the background on a timer the way Android
> does. Mom's own reminders work normally.

---

## Nothing to do: Flutter's Material notes

`flutter analyze` lists about 40 notes saying `package:flutter/material.dart` is
deprecated in favour of `package:material_ui`. That package has its own copy of
the Material classes, while GetX, the QR scanner and other packages still use
Flutter's, so switching now would break the app. Switch once those packages move
over; until then the notes are harmless.
