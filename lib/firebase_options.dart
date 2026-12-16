// Firebase client config for the DailyDose project (dailydose-ccd6e).
// Written by hand from android/app/google-services.json, matching the shape
// `flutterfire configure` produces. These values identify the app to
// Firebase; they are not secrets (access is controlled by firestore.rules).
//
// iOS is not registered yet: add an iOS app in Firebase → Project settings,
// then fill in `ios` below (or run `flutterfire configure`).

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'The iOS app is not registered in Firebase yet '
          '(see docs/FIREBASE_CONSOLE_SETUP.md).',
        );
      default:
        throw UnsupportedError('DailyDose supports Android and iOS only.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDkSGylNMiQhyXGK4haEZwaoR9NanQ22Io',
    appId: '1:58203757783:android:4903150e665551f6c0e492',
    messagingSenderId: '58203757783',
    projectId: 'dailydose-ccd6e',
    storageBucket: 'dailydose-ccd6e.firebasestorage.app',
  );
}
