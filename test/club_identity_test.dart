// EN: Unit tests for the club identity domain models (ClubCrest, ClubKit,
//     ClubIdentity) and the rival-crest deterministic generator.
// TR: Kulüp kimliği domain modelleri (ClubCrest, ClubKit, ClubIdentity) ve
//     deterministik rakip-amblem üreticisi için birim testleri.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club_identity/domain/models/club_crest.dart';
import 'package:tactic_master/features/club_identity/domain/models/club_identity.dart';
import 'package:tactic_master/features/club_identity/domain/models/club_kit.dart';
import 'package:tactic_master/features/club_identity/domain/models/kit_pattern.dart';
import 'package:tactic_master/features/club_identity/domain/models/logo_design.dart';
import 'package:tactic_master/features/club_identity/domain/rival_crest_generator.dart';

void main() {
  group('LogoDesign asset paths', () {
    test('every design maps to distinct base/detail files under assets/images/logo_designs/', () {
      final basePaths = LogoDesign.values.map((d) => d.basePath).toSet();
      final detailPaths = LogoDesign.values.map((d) => d.detailPath).toSet();
      expect(basePaths.length, LogoDesign.values.length);
      expect(detailPaths.length, LogoDesign.values.length);
      for (final design in LogoDesign.values) {
        expect(design.basePath, startsWith('assets/images/logo_designs/'));
        expect(design.basePath, endsWith('.png'));
        expect(design.detailPath, startsWith('assets/images/logo_designs/'));
        expect(design.detailPath, endsWith('.png'));
        expect(design.basePath, isNot(design.detailPath));
      }
    });
  });

  group('KitPattern.assetPath', () {
    test('plain has no asset (a solid-color kit)', () {
      expect(KitPattern.plain.assetPath, isNull);
    });

    test('every other pattern maps to a distinct file under assets/images/kit_patterns/', () {
      final nonPlain = KitPattern.values.where((p) => p != KitPattern.plain);
      final paths = nonPlain.map((p) => p.assetPath!).toSet();
      expect(paths.length, nonPlain.length);
      for (final path in paths) {
        expect(path, startsWith('assets/images/kit_patterns/'));
      }
    });
  });

  group('ClubCrest Firestore mapping', () {
    test('fromFirestore(toFirestoreMap()) round-trips all fields', () {
      final original = ClubCrest.initial().copyWith(design: LogoDesign.logo07);

      final restored = ClubCrest.fromFirestore(original.toFirestoreMap());

      expect(restored.design, original.design);
      expect(restored.color1.toARGB32(), original.color1.toARGB32());
      expect(restored.color2.toARGB32(), original.color2.toARGB32());
    });
  });

  group('ClubKit Firestore mapping', () {
    test('fromFirestore(toFirestoreMap()) round-trips all fields', () {
      final original = ClubKit.initialHome().copyWith(pattern: KitPattern.sash);
      final restored = ClubKit.fromFirestore(original.toFirestoreMap());

      expect(restored.pattern, original.pattern);
      expect(restored.color1.toARGB32(), original.color1.toARGB32());
      expect(restored.color2.toARGB32(), original.color2.toARGB32());
    });

    test('home and away initial kits are independent (project doc: ayrı seçilir)', () {
      final home = ClubKit.initialHome();
      final away = ClubKit.initialAway();
      expect(home.color1.toARGB32(), isNot(away.color1.toARGB32()));
    });
  });

  group('ClubIdentity Firestore mapping', () {
    test('fromFirestore(null) is ClubIdentity.initial()', () {
      final restored = ClubIdentity.fromFirestore(null);
      final initial = ClubIdentity.initial();
      expect(restored.crest.design, initial.crest.design);
      expect(restored.homeKit.pattern, initial.homeKit.pattern);
    });

    test('fromFirestore(toFirestoreMap()) round-trips crest and both kits', () {
      final original = ClubIdentity.initial().copyWith(
        crest: ClubCrest.initial().copyWith(design: LogoDesign.logo13),
        homeKit: ClubKit.initialHome().copyWith(pattern: KitPattern.horizontalHoops),
        awayKit: ClubKit.initialAway().copyWith(pattern: KitPattern.halves),
      );

      final restored = ClubIdentity.fromFirestore(original.toFirestoreMap());

      expect(restored.crest.design, LogoDesign.logo13);
      expect(restored.homeKit.pattern, KitPattern.horizontalHoops);
      expect(restored.awayKit.pattern, KitPattern.halves);
    });
  });

  group('crestForRivalName', () {
    test('is deterministic — the same name always produces the same crest', () {
      final a = crestForRivalName('Yildizspor');
      final b = crestForRivalName('Yildizspor');
      expect(a.design, b.design);
      expect(a.color1.toARGB32(), b.color1.toARGB32());
      expect(a.color2.toARGB32(), b.color2.toARGB32());
    });

    test('the two chosen colors are always distinct', () {
      for (final name in ['Yildizspor', 'Kartal SK', 'Deniz Yildizi', 'Anadolu FK']) {
        final crest = crestForRivalName(name);
        expect(crest.color1.toARGB32(), isNot(crest.color2.toARGB32()));
      }
    });

    test('different names tend to produce different crests', () {
      final a = crestForRivalName('Yildizspor');
      final b = crestForRivalName('Kartal SK');
      // EN/TR: Not a strict guarantee for every possible pair, but true for
      // this project's actual rival name pool — a cheap smoke test that the
      // generator isn't secretly constant.
      final identical = a.design == b.design && a.color1.toARGB32() == b.color1.toARGB32();
      expect(identical, isFalse);
    });
  });
}
