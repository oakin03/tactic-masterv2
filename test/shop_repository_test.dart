// EN: Unit tests for ShopRepository's wallet read/earn methods (project
//     doc section 10). claimIapPurchase isn't covered here — it calls the
//     Cloudflare Worker over HTTP (project doc section 12), so it's
//     verified by the Worker's own logic/deployment instead (see
//     workers/README.md), same as every other network boundary in this
//     project.
// TR: ShopRepository'nin cüzdan okuma/kazanma metotları için birim
//     testleri (proje dokümanı bölüm 10). claimIapPurchase burada
//     kapsanmıyor — HTTP üzerinden Cloudflare Worker'ı çağırır (proje
//     dokümanı bölüm 12), bu yüzden bu projedeki diğer her ağ sınırı gibi
//     Worker'ın kendi mantığı/dağıtımıyla doğrulanır (bkz.
//     workers/README.md).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/shop/data/shop_repository.dart';

void main() {
  group('ShopRepository', () {
    test('watchWallet emits zero when no wallet document exists yet', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ShopRepository(firestore: firestore);

      final wallet = await repository.watchWallet('club-1').first;

      expect(wallet.diamonds, 0);
      expect(wallet.softCurrency, 0);
    });

    test('watchWallet emits the stored balances', () async {
      final firestore = FakeFirebaseFirestore();
      await firestore
          .collection('clubs')
          .doc('club-1')
          .collection('wallet')
          .doc('current')
          .set({'diamonds': 40, 'softCurrency': 200});
      final repository = ShopRepository(firestore: firestore);

      final wallet = await repository.watchWallet('club-1').first;

      expect(wallet.diamonds, 40);
      expect(wallet.softCurrency, 200);
    });

    test('earnSoftCurrencyForMatch grants the win reward and never touches diamonds',
        () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ShopRepository(firestore: firestore);

      await repository.earnSoftCurrencyForMatch('club-1', won: true, drew: false);

      final wallet = await repository.watchWallet('club-1').first;
      expect(wallet.softCurrency, 20);
      expect(wallet.diamonds, 0);
    });

    test('earnSoftCurrencyForMatch accumulates across multiple matches', () async {
      final firestore = FakeFirebaseFirestore();
      final repository = ShopRepository(firestore: firestore);

      await repository.earnSoftCurrencyForMatch('club-1', won: true, drew: false);
      await repository.earnSoftCurrencyForMatch('club-1', won: false, drew: true);
      await repository.earnSoftCurrencyForMatch('club-1', won: false, drew: false);

      final wallet = await repository.watchWallet('club-1').first;
      expect(wallet.softCurrency, 20 + 10 + 5);
    });
  });
}
