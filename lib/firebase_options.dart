import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Which Firebase project and app each platform uses.
///
/// Same shape as the file `flutterfire configure` writes, so that command can
/// replace it. These keys identify the app and are not secrets: access is
/// controlled by `firestore.rules`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError('Firebase is not set up for $defaultTargetPlatform'),
    };
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyB2xqEB5zDFnYHRs1WD8KYnNJKAvGljGWI',
    appId: '1:383188082818:web:65ec18137710e25c61949b',
    messagingSenderId: '383188082818',
    projectId: 'scrap-bubble',
    authDomain: 'scrap-bubble.firebaseapp.com',
    storageBucket: 'scrap-bubble.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyADbTBTAdlIAnLGgUPy53Xr-HwVqyZh0wc',
    appId: '1:383188082818:android:011086d49a8d3b3061949b',
    messagingSenderId: '383188082818',
    projectId: 'scrap-bubble',
    storageBucket: 'scrap-bubble.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAYe-dLXX62pKUM4fI3TlORufx51OYFT2Y',
    appId: '1:383188082818:ios:2fae95504de99f0461949b',
    messagingSenderId: '383188082818',
    projectId: 'scrap-bubble',
    storageBucket: 'scrap-bubble.firebasestorage.app',
    iosBundleId: 'io.appscaled.scrapBubble',
  );
}
