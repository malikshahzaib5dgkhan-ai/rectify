import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform, kIsWeb;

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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBkZAGzG99EH6WVYBvHXp0-ljBfNSpqk08',
    appId: '1:613102217830:android:41bb5d08ad30704e2e1ba7',
    messagingSenderId: '613102217830',
    projectId: 'rentify-89c29',
    storageBucket: 'rentify-89c29.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBkZAGzG99EH6WVYBvHXp0-ljBfNSpqk08',
    appId: '1:613102217830:ios:41bb5d08ad30704e2e1ba7',
    messagingSenderId: '613102217830',
    projectId: 'rentify-89c29',
    storageBucket: 'rentify-89c29.firebasestorage.app',
    iosBundleId: 'com.example.rentify',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyBkZAGzG99EH6WVYBvHXp0-ljBfNSpqk08',
    appId: '1:613102217830:ios:41bb5d08ad30704e2e1ba7',
    messagingSenderId: '613102217830',
    projectId: 'rentify-89c29',
    storageBucket: 'rentify-89c29.firebasestorage.app',
    iosBundleId: 'com.example.rentify',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBkZAGzG99EH6WVYBvHXp0-ljBfNSpqk08',
    appId: '1:613102217830:web:appIdHere',
    messagingSenderId: '613102217830',
    projectId: 'rentify-89c29',
    authDomain: 'rentify-89c29.firebaseapp.com',
    storageBucket: 'rentify-89c29.firebasestorage.app',
    measurementId: 'G-MEASUREMENT_ID',
  );
}
