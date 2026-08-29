// EN: Unit tests for ClubIdentityRepository. Uses fake_cloud_firestore
//     instead of a real Firebase backend.
// TR: ClubIdentityRepository için birim testleri. Gerçek bir Firebase
//     backend yerine fake_cloud_firestore kullanır.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club_identity/data/club_identity_repository.dart';
import 'package:tactic_master/features/club_identity/domain/models/club_identity.dart';
import 'package:tactic_master/features/club_identity/domain/models/logo_design.dart';

const _clubId = 'club-1';

void main() {
  group('ClubIdentityRepository', () {
    test('watchIdentity emits ClubIdentity.initial() when no document exists yet', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ClubIdentityRepository(firestore: firestore);

      final identity = await repository.watchIdentity(_clubId).first;
      expect(identity.crest.design, ClubIdentity.initial().crest.design);
    });

    test('saveIdentity persists and watchIdentity reflects the saved choice', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ClubIdentityRepository(firestore: firestore);
      final identity = ClubIdentity.initial().copyWith(
        crest: ClubIdentity.initial().crest.copyWith(design: LogoDesign.logo07),
      );

      await repository.saveIdentity(_clubId, identity);

      final restored = await repository.watchIdentity(_clubId).first;
      expect(restored.crest.design, LogoDesign.logo07);
    });

    test('saveIdentity can be called again to overwrite — not a create-once guard', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ClubIdentityRepository(firestore: firestore);

      await repository.saveIdentity(
        _clubId,
        ClubIdentity.initial().copyWith(crest: ClubIdentity.initial().crest.copyWith(design: LogoDesign.logo02)),
      );
      await repository.saveIdentity(
        _clubId,
        ClubIdentity.initial().copyWith(crest: ClubIdentity.initial().crest.copyWith(design: LogoDesign.logo15)),
      );

      final restored = await repository.watchIdentity(_clubId).first;
      expect(restored.crest.design, LogoDesign.logo15);
    });
  });
}
