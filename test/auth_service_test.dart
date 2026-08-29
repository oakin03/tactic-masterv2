// EN: Unit tests for AuthService's guest sign-in flow and the guard clause
//     on linking a guest account with Google. Uses firebase_auth_mocks and
//     fake_cloud_firestore instead of a real Firebase backend.
// TR: AuthService'in misafir girişi akışı ve misafir hesabı Google'a bağlama
//     koruma koşulu için birim testleri. Gerçek bir Firebase backend yerine
//     firebase_auth_mocks ve fake_cloud_firestore kullanır.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/core/services/auth_service.dart';

void main() {
  group('AuthService.continueAsGuest', () {
    test('creates a users/{uid} profile marked as a guest', () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth();
      final service = AuthService(firebaseAuth: auth, firestore: firestore);

      await service.continueAsGuest();

      final uid = auth.currentUser!.uid;
      final doc = await firestore.collection('users').doc(uid).get();

      expect(doc.exists, isTrue);
      expect(doc.data()!['isGuest'], isTrue);
      expect(doc.data()!['onboardingCompleted'], isFalse);
      expect(doc.data()!['authProviders'], contains('anonymous'));
    });

    test('does not overwrite onboardingCompleted on a second sign-in', () async {
      final firestore = FakeFirebaseFirestore();
      final auth = MockFirebaseAuth();
      final service = AuthService(firebaseAuth: auth, firestore: firestore);

      await service.continueAsGuest();
      final uid = auth.currentUser!.uid;
      await firestore
          .collection('users')
          .doc(uid)
          .update({'onboardingCompleted': true});

      await service.continueAsGuest();

      final doc = await firestore.collection('users').doc(uid).get();
      expect(doc.data()!['onboardingCompleted'], isTrue);
    });
  });

  group('AuthService.linkGuestAccountWithGoogle', () {
    test('throws when no user is signed in', () async {
      final auth = MockFirebaseAuth(signedIn: false);
      final service = AuthService(
        firebaseAuth: auth,
        firestore: FakeFirebaseFirestore(),
      );

      expect(
        () => service.linkGuestAccountWithGoogle(),
        throwsA(isA<StateError>()),
      );
    });

    test('throws when the signed-in user is not a guest', () async {
      final auth = MockFirebaseAuth(
        mockUser: MockUser(isAnonymous: false, uid: 'google-user'),
        signedIn: true,
      );
      final service = AuthService(
        firebaseAuth: auth,
        firestore: FakeFirebaseFirestore(),
      );

      expect(
        () => service.linkGuestAccountWithGoogle(),
        throwsA(isA<StateError>()),
      );
    });
  });
}
