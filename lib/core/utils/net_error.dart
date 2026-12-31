import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

/// Waits for a Firestore write so an error can be shown, but not for long:
/// offline, the write is kept on the phone and sent later, and its future
/// only completes then.
Future<void> savedOrQueued(Future<void> write) {
  Future<void> wait() async => await write;
  return wait().timeout(const Duration(seconds: 3), onTimeout: () {});
}

/// Whether [e] means "no internet". Firebase Auth and Firestore each have
/// their own code for it.
bool isOfflineError(Object e) =>
    e is TimeoutException ||
    (e is FirebaseException && const {'network-request-failed', 'unavailable'}.contains(e.code));
