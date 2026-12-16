# DailyDose — Setup

DailyDose needs a Firebase project: Firestore holds the family's shared
data, Anonymous Auth identifies each phone, Cloud Messaging delivers pushes,
and two Cloud Functions decide *when* to push. Steps 1–4 are one-time.

## 1. Create the Firebase project

1. <https://console.firebase.google.com> → **Add project** (e.g. `dailydose`).
2. **Build → Authentication → Get started → Sign-in method → Anonymous → Enable.**
3. **Build → Firestore Database → Create database** (production mode, pick a
   region near the family).
4. **Upgrade to the Blaze (pay-as-you-go) plan.** Cloud Functions require it.
   A single family stays far inside the free quota (the missed-dose check
   runs 96 times a day); set a small budget alert to be safe.

## 2. Connect the app

```powershell
dart pub global activate flutterfire_cli
```
```powershell
firebase login
```
```powershell
flutterfire configure --project=<your-project-id> --platforms=android,ios
```

This overwrites `lib/firebase_options.dart` (currently a placeholder that
throws at launch) and writes `android/app/google-services.json` /
`ios/Runner/GoogleService-Info.plist`.

**iOS only:** pushes need an APNs key. Apple Developer → Keys → create a
key with *Apple Push Notifications service*, upload it in Firebase →
Project settings → Cloud Messaging → Apple app configuration. In Xcode,
add the **Push Notifications** capability to the Runner target.

## 3. Deploy rules and functions

```powershell
cd functions; npm install; cd ..
```
```powershell
firebase use <your-project-id>
```
```powershell
firebase deploy --only firestore,functions
```

## 4. Run

```powershell
flutter run
```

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

Default Flutter icon for now. When the logo is ready, export a 1024×1024
PNG to `assets/icon/app_icon.png` and follow
[ICON_DESIGN.md](ICON_DESIGN.md)'s `flutter_launcher_icons` steps.
