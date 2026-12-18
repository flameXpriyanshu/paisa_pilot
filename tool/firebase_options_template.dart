// Placeholder for lib/firebase_options.dart, which is not in the repository.
//
// To run the app, create the real file for your own Firebase project:
//   dart pub global activate flutterfire_cli
//   flutterfire configure --platforms=android
// CI copies this file to lib/firebase_options.dart so the app compiles.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError('Run flutterfire configure for this platform.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR-API-KEY',
    appId: 'YOUR-APP-ID',
    messagingSenderId: 'YOUR-SENDER-ID',
    projectId: 'YOUR-PROJECT-ID',
    storageBucket: 'YOUR-PROJECT-ID.firebasestorage.app',
  );
}
