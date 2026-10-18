// Firebase app settings (decisions D15, project endless-mahjong-68b29). Not secrets: these identifiers ship inside
// every build. Regenerate with `firebase apps:sdkconfig` if the apps are ever re-registered.
import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => Platform.isIOS ? ios : android;

  static const ios = FirebaseOptions(
    apiKey: 'AIzaSyAfNKCmNjtmQ9iITIIiBKwAJRbG2M0R1Dc',
    appId: '1:494682114906:ios:61881265d202381be24163',
    messagingSenderId: '494682114906',
    projectId: 'endless-mahjong-68b29',
    storageBucket: 'endless-mahjong-68b29.firebasestorage.app',
    iosBundleId: 'dev.badral.endlessmahjong',
  );

  static const android = FirebaseOptions(
    apiKey: 'AIzaSyD3Rthm4aLOUgw8M__i7LgrUkeYpNzAdnY',
    appId: '1:494682114906:android:1da42587852c40bae24163',
    messagingSenderId: '494682114906',
    projectId: 'endless-mahjong-68b29',
    storageBucket: 'endless-mahjong-68b29.firebasestorage.app',
  );
}
