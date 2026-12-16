# DailyDose — Firebase setup in the browser

Use this guide to set up Firebase in the website instead of the command
line. It's useful when the `firebase` command line is logged in to a different
Google account than the one you want to use.

Everything here happens at <https://console.firebase.google.com>, signed in
with the account that should own DailyDose. Only one step needs Claude, and
pushes (step 7) still need the command line.

## Checklist

- [ ] 1. Create the project
- [ ] 2. Turn on Anonymous sign-in
- [ ] 3. Create the Firestore database
- [ ] 4. Paste the security rules
- [ ] 5. Add the Android app and download `google-services.json`
- [ ] 6. Hand the file to Claude, who builds `firebase_options.dart` and the APK
- [ ] 7. *(later)* Pushes: Blaze plan + Cloud Functions

## 1. Create the project

1. Check the top-right avatar to confirm it's the account you want.
2. Click **Create a project** (or **Add project**).
3. Name it **DailyDose**. Firebase shows a project ID under the name, such as
   `dailydose-1a2b3`; write it down.
4. Google Analytics: turn it **off**, since it isn't needed.
5. Click **Create project**, wait, then click **Continue**.

## 2. Turn on Anonymous sign-in

1. In the left menu, go to **Build → Authentication** and click **Get started**.
2. Open the **Sign-in method** tab and choose **Anonymous**.
3. Turn on **Enable**, then click **Save**.

## 3. Create the Firestore database

1. In the left menu, go to **Build → Firestore Database** and click
   **Create database**.
2. Database ID: leave it as `(default)`.
3. Location: **`asia-south1` (Mumbai)**. It can't be changed later.
4. Choose **Start in production mode**, then click **Create**.

## 4. Paste the security rules

1. In Firestore Database, open the **Rules** tab.
2. Delete everything in the editor.
3. Open `firestore.rules` from the project folder (`I:\Work\DailyDose\firestore.rules`)
   in Notepad or VS Code, copy all of it, and paste it into the editor.
4. Click **Publish**.

Firestore makes the indexes the app needs automatically, so there is
nothing to set up for `firestore.indexes.json`.

## 5. Add the Android app

1. Click the **gear icon** next to *Project Overview* and choose
   **Project settings**.
2. Under **Your apps**, click the **Android** icon.
3. Fill in:
   - **Android package name:** `com.dailydose.dailydose`. It must match exactly.
   - **App nickname:** DailyDose
   - **Debug signing certificate SHA-1:** leave it empty. Anonymous sign-in
     doesn't need it.
4. Click **Register app**.
5. Click **Download google-services.json**.
6. Skip the rest of the wizard. Click **Next** until **Continue to console**;
   Claude handles the Gradle part.
7. Move the downloaded file to `I:\Work\DailyDose\android\app\google-services.json`.

**iPhone:** skip this for now. If someone in the family uses an iPhone, the
iOS app is added in the same place later, and its pushes also need an Apple
developer account.

## 6. Hand it to Claude

Tell Claude: **"google-services.json is in android/app"**. Claude will then:
- write `lib/firebase_options.dart` from that file, replacing the placeholder
  that makes the app close at launch
- build the APK
- commit the config on a `feature/firebase-setup` branch

`google-services.json` is client config, not a secret, so it is safe to commit.

After that, the app works: Mom marks things, her reminders ring, and the
family sees her progress when they open the app.

## 7. Later: pushes between phones

The family only gets a push when Mom takes or misses something if the two
Cloud Functions are deployed. The website can't upload them, so this part
needs the command line:

1. In the console, click **Upgrade** at the bottom of the left menu, choose the
   **Blaze** plan and add a billing account. A single family stays within the
   free allowance. Set a budget alert (e.g. $1) when it asks.
2. Switch the command line to the DailyDose account:

   ```powershell
   firebase login:add
   ```
   ```powershell
   firebase login:use <the DailyDose account email>
   ```
3. Deploy, using the project ID from step 1:

   ```powershell
   cd functions; npm install; cd ..
   ```
   ```powershell
   firebase deploy --only functions --project <project-id>
   ```

Then go back to the main guide, [SETUP.md](SETUP.md), for building and
installing the APK (steps 6–7 there).
