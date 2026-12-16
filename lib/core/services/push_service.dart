import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../constants/app_constants.dart';
import 'notification_service.dart';

/// Firebase Cloud Messaging: keeps this phone's token on its member doc so
/// the Cloud Functions can push "Mom took her 8 AM Metformin" / "Mom missed
/// lunch" to everyone else in the family.
class PushService extends GetxService {
  final _fcm = FirebaseMessaging.instance;
  StreamSubscription<String>? _tokenSub;

  Future<PushService> init() async {
    FirebaseMessaging.onMessage.listen((msg) {
      final n = msg.notification;
      if (n != null) {
        Get.find<NotificationService>().showFamilyUpdate(n.title, n.body);
      }
    });
    return this;
  }

  /// Ask permission and register this phone's token under the member doc.
  Future<void> register({required String familyId, required String uid}) async {
    try {
      await _fcm.requestPermission(alert: true, badge: true, sound: true);
      final ref = FirebaseFirestore.instance
          .collection(Col.families)
          .doc(familyId)
          .collection(Col.members)
          .doc(uid);
      // onRegistered fires with the token now and again whenever it rotates.
      await _tokenSub?.cancel();
      _tokenSub = _fcm.onRegistered.listen((t) => ref.update({'fcmToken': t}));
      await _fcm.register();
    } catch (e) {
      debugPrint('FCM registration failed: $e');
    }
  }

  Future<void> unregister() async {
    try {
      await _tokenSub?.cancel();
      await _fcm.unregister();
    } catch (_) {}
  }
}
