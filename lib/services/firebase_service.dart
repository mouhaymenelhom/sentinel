import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'package:sentinel/firebase_options.dart';

/// Firebase bootstrap (service layer: no UI, no state).
class FirebaseService {
  FirebaseService({FirebaseAuth? auth}) : _auth = auth;

  final FirebaseAuth? _auth;

  /// Initialises Firebase and signs in anonymously.
  /// Returns false (never throws) when Firebase is not configured/reachable.
  Future<bool> init() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final auth = _auth ?? FirebaseAuth.instance;
      if (auth.currentUser == null) {
        await auth.signInAnonymously();
      }
      return true;
    } catch (e) {
      debugPrint('Firebase unavailable, SMS stays simulated: $e');
      return false;
    }
  }
}