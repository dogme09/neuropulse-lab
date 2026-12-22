import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase options for NeuroPulse Lab (Kuralgames) across Android & Web.
/// Project: inspirational-fragment-p6t0w • Firestore DB: neuropulse-lab-db
class DefaultFirebaseOptions {
  static const String firestoreDatabaseId = 'neuropulse-lab-db';

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBmRPjrKo_uTMQF-hSnAO0hIt1H5lblLlM',
    appId: '1:1057051624971:web:cd2a1b1af5c085b6d2690e',
    messagingSenderId: '1057051624971',
    projectId: 'inspirational-fragment-p6t0w',
    authDomain: 'inspirational-fragment-p6t0w.firebaseapp.com',
    storageBucket: 'inspirational-fragment-p6t0w.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAoUzwuyROpyLQo9Wqwj5snvzmQ-7llYuU',
    appId: '1:1057051624971:android:d8704b60a0c04f11d2690e',
    messagingSenderId: '1057051624971',
    projectId: 'inspirational-fragment-p6t0w',
    storageBucket: 'inspirational-fragment-p6t0w.firebasestorage.app',
  );
}
