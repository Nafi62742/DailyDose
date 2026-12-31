import 'dart:async';

import 'package:firebase_core/firebase_core.dart';

/// Whether [e] means "no internet". Firebase Auth and Firestore each have
/// their own code for it.
bool isOfflineError(Object e) =>
    e is TimeoutException ||
    (e is FirebaseException && const {'network-request-failed', 'unavailable'}.contains(e.code));
