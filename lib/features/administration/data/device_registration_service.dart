import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceRegistrationService {
  DeviceRegistrationService({
    FirebaseFirestore? firestore,
    FirebaseMessaging? messaging,
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseFirestore _firestore;
  final FirebaseMessaging _messaging;

  Future<void> register(User user) async {
    final preferences = await SharedPreferences.getInstance();
    var deviceId = preferences.getString('administration_device_id');
    if (deviceId == null) {
      final random = Random.secure();
      deviceId = List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await preferences.setString('administration_device_id', deviceId);
    }

    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    String? token;
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      try {
        final permission = await _messaging.requestPermission();
        if (permission.authorizationStatus == AuthorizationStatus.authorized ||
            permission.authorizationStatus == AuthorizationStatus.provisional) {
          token = await _messaging.getToken();
        }
      } catch (_) {
        // El inicio de sesión no debe fallar si FCM no está disponible.
      }
    }

    final device = <String, dynamic>{
      'deviceId': deviceId,
      'platform': platform,
      'pushToken': token,
      'pushEnabled': token != null,
      'lastSeenAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
    final userRef = _firestore.collection('users').doc(user.uid);
    final batch = _firestore.batch();
    batch.set(
      userRef.collection('devices').doc(deviceId),
      device,
      SetOptions(merge: true),
    );
    batch.set(userRef.collection('authEvents').doc(), {
      'type': 'sign_in',
      'uid': user.uid,
      'deviceId': deviceId,
      'platform': platform,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }
}
