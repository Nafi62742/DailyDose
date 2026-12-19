# Finish setting up DailyDose

These steps are what Claude can't do for you: they need your own password, your
billing account, or a Mac. Everything else is already done in the code.

| # | Step | Why | Time |
|---|---|---|---|
| 1 | Make your release signing key | Needed for the Play Store, and so updates install over the old app | 5 min |
| 2 | Turn on pushes between phones | Without it, family phones never get "Mom took her medicine" / "missed" alerts | 10 min |
| 3 | *(only if someone uses an iPhone)* Add the iOS app | The iPhone build can't start without it | 30 min, needs a Mac |

Already done for you: Android build-tools upgraded for Flutter 3.50, release
signing wired in (it waits for your key), Cloud Functions checked (they load and
have their packages locked).

---

## 1. Make your release signing key

Until you do this, APKs are signed with a temporary "debug" key. They install and
work, but the Play Store refuses them.

1. Make a folder for the key **outside the project**, for example
   `C:\Users\Racer\keys`, and create the key there (Java is already installed):

   ```powershell
   keytool -genkeypair -v -keystore C:\Users\Racer\keys\dailydose-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias dailydose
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

## 2. Turn on pushes between phones

1. Open the [Firebase console](https://console.firebase.google.com/), project
   **dailydose-ccd6e**.
2. Click **Upgrade** at the bottom of the left menu, choose **Blaze**, and add a
   billing account. One family stays inside the free allowance. When it offers a
   budget alert, set one (for example $1).
3. On this computer, sign the Firebase command line in to the account that owns
   the project:

   ```powershell
   firebase login:add
   ```
   ```powershell
   firebase login:use <the account that owns dailydose-ccd6e>
   ```
4. Deploy the functions and the database rules:

   ```powershell
   firebase deploy --only functions,firestore:rules --project dailydose-ccd6e
   ```

   The first deploy takes a few minutes and may ask to turn on a few Google Cloud
   APIs; answer **yes**.
5. Check: on one phone mark a medicine as taken; the other phones should get a
   push within a few seconds.

## 3. (Only for iPhones) Add the iOS app

Skip this if everyone uses Android.

1. In the Firebase console: **Project settings → Add app → iOS**, bundle ID
   `com.dailydose.dailydose`. Download `GoogleService-Info.plist` and put it in
   `ios\Runner\`.
2. Tell Claude it's there, so it can fill in the iOS part of
   `lib/firebase_options.dart`.
3. For pushes on iPhone: in your Apple Developer account make an **APNs key**,
   then upload it in Firebase under **Project settings → Cloud Messaging → Apple
   app configuration**.
4. Build and install from a Mac with Xcode (`flutter build ios`).

---

## Nothing to do: Flutter's Material notes

`flutter analyze` lists about 40 notes saying `package:flutter/material.dart` is
deprecated in favour of `package:material_ui`. That package has its own copy of
the Material classes, while GetX, the QR scanner and other packages still use
Flutter's, so switching now would break the app. Switch once those packages move
over; until then the notes are harmless.
