import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: "AIzaSyD7J1m-3CzzUMd8KBbxBJNse5ydiGpxISs",
      authDomain: "dbcrudheladeria.firebaseapp.com",
      projectId: "dbcrudheladeria",
      storageBucket: "dbcrudheladeria.firebasestorage.app",
      messagingSenderId: "311429330534",
      appId: "1:311429330534:web:a5cb60abb269e5d12a5fa7",
    );
  }
}