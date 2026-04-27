// File generated manually from Firebase CLI app configs.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'Firebase no esta configurado para esta plataforma en este proyecto.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyC_2avsYAsxWhtrKDvj8EeqDjm5BxtmmKs',
    appId: '1:415340094294:web:928ddaabb9e75c72366cf7',
    messagingSenderId: '415340094294',
    projectId: 'admonconjuntos',
    authDomain: 'admonconjuntos.firebaseapp.com',
    storageBucket: 'admonconjuntos.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBFK-rHzYyKBJSkD1mWsaHccsL_HME124U',
    appId: '1:415340094294:android:bca63ce854017230366cf7',
    messagingSenderId: '415340094294',
    projectId: 'admonconjuntos',
    storageBucket: 'admonconjuntos.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBqLRJn08XMphWTn_nqOb2e_m3i8dbc9lA',
    appId: '1:415340094294:ios:7dcb9b11df276493366cf7',
    messagingSenderId: '415340094294',
    projectId: 'admonconjuntos',
    storageBucket: 'admonconjuntos.firebasestorage.app',
    iosBundleId: 'com.admonconjuntos.juninii',
  );
}
