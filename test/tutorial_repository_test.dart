// EN: Unit tests for TutorialRepository.completeOnboarding — specifically
//     that it succeeds even when users/{uid} doesn't exist yet, which a
//     plain `update()` would reject with NOT_FOUND (the bug this test
//     guards against — see the repository's header for the real-world case
//     that surfaced it).
// TR: TutorialRepository.completeOnboarding için birim testleri — özellikle
//     users/{uid} henüz yoksa bile başarılı olması, ki düz bir `update()`
//     bunu NOT_FOUND ile reddederdi (bu testin karşı koruduğu hata — onu
//     ortaya çıkaran gerçek durum için repository'nin başlığına bakın).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/onboarding/tutorial/data/tutorial_repository.dart';

const _uid = 'uid-1';

void main() {
  group('TutorialRepository.completeOnboarding', () {
    test('succeeds and sets onboardingCompleted even when users/{uid} does not exist yet', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = TutorialRepository(firestore: firestore);

      await repository.completeOnboarding(_uid);

      final doc = await firestore.collection('users').doc(_uid).get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['onboardingCompleted'], isTrue);
    });

    test('preserves other existing fields on the profile (merge, not overwrite)', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore.collection('users').doc(_uid).set({'isGuest': true, 'language': 'tr'});
      final repository = TutorialRepository(firestore: firestore);

      await repository.completeOnboarding(_uid);

      final doc = await firestore.collection('users').doc(_uid).get();
      expect(doc.data()!['onboardingCompleted'], isTrue);
      expect(doc.data()!['isGuest'], isTrue);
      expect(doc.data()!['language'], 'tr');
    });
  });
}
