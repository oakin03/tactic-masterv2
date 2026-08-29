// EN: Unit tests for the shop's domain models and static catalog (project
//     doc sections 9/10/12) — Wallet, PackOffer, and the pack/diamond
//     catalog constants (hardcoded rather than Firestore-backed, see
//     pack_catalog.dart's header comment for why).
// TR: Mağazanın domain modelleri ve statik kataloğu için birim testleri
//     (proje dokümanı bölüm 9/10/12) — Wallet, PackOffer, ve paket/elmas
//     katalog sabitleri (Firestore yerine sabit kodlanmış, nedeni için
//     pack_catalog.dart'ın başlık yorumuna bakın).
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';
import 'package:tactic_master/features/shop/domain/models/pack_offer.dart';
import 'package:tactic_master/features/shop/domain/models/wallet.dart';
import 'package:tactic_master/features/shop/domain/pack_catalog.dart';

void main() {
  group('Wallet', () {
    test('zero() has no balance', () {
      const wallet = Wallet.zero();
      expect(wallet.diamonds, 0);
      expect(wallet.softCurrency, 0);
    });

    test('fromFirestore(null) is all zeros', () {
      final wallet = Wallet.fromFirestore(null);
      expect(wallet.diamonds, 0);
      expect(wallet.softCurrency, 0);
    });

    test('fromFirestore reads both balances', () {
      final wallet = Wallet.fromFirestore({'diamonds': 80, 'softCurrency': 150});
      expect(wallet.diamonds, 80);
      expect(wallet.softCurrency, 150);
    });
  });

  group('PackOffer', () {
    test('fromFirestore maps a soft-currency pack', () {
      final pack = PackOffer.fromFirestore('pack_1', {
        'size': 1,
        'currency': 'soft',
        'cost': 150,
        'imagePath': 'assets/images/packs/pack_1_placeholder.png',
      });
      expect(pack.size, 1);
      expect(pack.currency, PackCurrency.soft);
      expect(pack.cost, 150);
    });

    test('fromFirestore maps a diamonds pack', () {
      final pack = PackOffer.fromFirestore('pack_2', {
        'size': 2,
        'currency': 'diamonds',
        'cost': 80,
        'imagePath': 'assets/images/packs/pack_2_placeholder.png',
      });
      expect(pack.currency, PackCurrency.diamonds);
    });
  });

  group('pack catalog constants', () {
    test('packsCatalog has 3 packs with unique ids', () {
      expect(packsCatalog.length, 3);
      expect(packsCatalog.map((p) => p.id).toSet().length, 3);
    });

    test('packOddsByLeague covers all 4 league types with weights summing positively', () {
      for (final type in LeagueType.values) {
        final tiers = packOddsByLeague[type];
        expect(tiers, isNotNull);
        expect(tiers!.fold<int>(0, (sum, t) => sum + t.weight), greaterThan(0));
      }
    });

    test('diamondPacks have unique productIds', () {
      expect(diamondPacks.map((p) => p.productId).toSet().length, diamondPacks.length);
    });
  });
}
