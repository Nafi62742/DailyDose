// PLACEHOLDER — replace by running `flutterfire configure` from the project
// root (see docs/SETUP.md). That command overwrites this whole file with
// your Firebase project's real keys and also writes
// android/app/google-services.json and ios/Runner/GoogleService-Info.plist.
//
// Until then the app compiles but Firebase.initializeApp fails at launch.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'Firebase is not configured yet. Run `flutterfire configure` '
          '(see docs/SETUP.md).',
        );
      default:
        throw UnsupportedError('DailyDose supports Android and iOS only.');
    }
  }
}
