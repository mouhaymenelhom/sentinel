import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sentinel/services/firebase_service.dart';

final firebaseServiceProvider = Provider<FirebaseService>((_) => FirebaseService());

/// Resolves once to true when Firebase is ready, false when unavailable.
final firebaseReadyProvider =
    FutureProvider<bool>((ref) => ref.read(firebaseServiceProvider).init());
