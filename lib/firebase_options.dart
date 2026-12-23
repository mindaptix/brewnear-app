import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyALU7KxQgJVxIOz35R9x80R21P4pn7sv7Y',
    appId: '1:1081807485009:android:1f425347bed0294d422070',
    messagingSenderId: '1081807485009',
    projectId: 'brewnear-37d93',
    storageBucket: 'brewnear-37d93.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD8BrkJzYclyrExV_Bam0ISWrBfppIUVTo',
    appId: '1:1081807485009:ios:fa2cda58d004bd01422070',
    messagingSenderId: '1081807485009',
    projectId: 'brewnear-37d93',
    storageBucket: 'brewnear-37d93.firebasestorage.app',
    iosBundleId: 'com.brewnear.brewnear',
  );
}
