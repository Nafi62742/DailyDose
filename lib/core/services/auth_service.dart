import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

/// Anonymous Firebase sign-in: no passwords for an elderly patient to
/// remember. The uid identifies this phone as a family member; membership
/// comes from joining with the family's code.
class AuthService extends GetxService {
  // Getter, not a field: nothing touches Firebase until it is used (lets
  // widget tests swap in a fake service).
  FirebaseAuth get _auth => FirebaseAuth.instance;

  Future<AuthService> init() async {
    if (_auth.currentUser == null) {
      await _auth.signInAnonymously();
    }
    return this;
  }

  String get uid => _auth.currentUser!.uid;
}
