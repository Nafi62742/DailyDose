import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// Anonymous Firebase sign-in: no passwords for an elderly patient to
/// remember. The uid identifies this phone as a family member; membership
/// comes from joining with the family's code.
class AuthService extends GetxService {
  // Getter, not a field: nothing touches Firebase until it is used (lets
  // widget tests swap in a fake service).
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Signs in at startup if it can. A new phone may be offline: the app must
  /// still open, so a failure is left for [ensureSignedIn] to retry.
  Future<AuthService> init() async {
    try {
      await ensureSignedIn();
    } catch (e) {
      debugPrint('Sign-in at startup failed, will retry on create/join: $e');
    }
    return this;
  }

  bool get isSignedIn => _auth.currentUser != null;

  /// Signs in unless this phone already is. Throws when it can't (offline).
  /// The timeout keeps a dead connection from holding up the splash screen.
  Future<void> ensureSignedIn() async {
    if (isSignedIn) return;
    await _auth.signInAnonymously().timeout(const Duration(seconds: 8));
  }

  /// Deletes this phone's anonymous account. The next family gets a new one.
  Future<void> deleteAccount() async {
    try {
      await _auth.currentUser?.delete();
    } catch (e) {
      debugPrint('Could not delete the account, signing out instead: $e');
      await _auth.signOut();
    }
  }

  /// Only valid once signed in.
  String get uid => _auth.currentUser!.uid;
}
