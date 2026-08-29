// EN: Riverpod providers exposing AuthService and the live Firebase auth
//     state stream. Lives in core/ (not a single feature) because both the
//     onboarding flow, the settings screen and the app router depend on it.
// TR: AuthService'i ve canlı Firebase auth state stream'ini sunan Riverpod
//     provider'ları. Tek bir feature'a değil core/'a ait, çünkü hem
//     onboarding akışı hem ayarlar ekranı hem de app router buna bağımlı.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges();
});
