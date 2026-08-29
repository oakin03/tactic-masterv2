// EN: Reads/writes clubs/{clubId}/facilities/current (Faz 13; Faz 18 made
//     upgrades time-based — see facility_type.dart's header). Starting an
//     upgrade follows the exact transactional pattern PackOpeningService
//     established for spending currency (project doc's client-side economy
//     trust model — see that file's header comment): read the wallet
//     balance and the facility's current level/pending-state inside one
//     transaction, verify the balance/max-level/not-already-upgrading, then
//     debit the wallet and record when the upgrade completes atomically.
//     No server cron exists in this project (Spark-plan/no-Blaze
//     constraint), so [resolveDueUpgrades] is the client-side finalization
//     step — called opportunistically whenever the facility screen is open
//     (see facility_screen.dart) — that actually applies the level-up once
//     enough wall-clock time has passed, the same "client checks and
//     finalizes on next visit" pattern this project already uses for league
//     season rollover.
// TR: clubs/{clubId}/facilities/current'ı okur/yazar (Faz 13; Faz 18
//     yükseltmeleri zaman tabanlı yaptı — bkz. facility_type.dart'ın
//     başlığı). Bir yükseltme başlatmak, PackOpeningService'in para
//     harcamak için kurduğu aynı transaction desenini izler (proje
//     dokümanının client-side ekonomi güven modeli — bkz. o dosyanın
//     başlık yorumu): cüzdan bakiyesini ve tesisin mevcut seviyesini/
//     bekleme durumunu tek bir transaction içinde oku, bakiyeyi/azami
//     seviyeyi/zaten-yükseltilmiyor-olduğunu doğrula, sonra cüzdanı düş ve
//     yükseltmenin ne zaman biteceğini atomik olarak kaydet. Bu projede
//     sunucu cron'u yok (Spark plan/Blaze yok kısıtı), bu yüzden
//     [resolveDueUpgrades] — tesis ekranı açıldığında fırsatçı şekilde
//     çağrılan (bkz. facility_screen.dart) — yeterli gerçek zaman geçtiğinde
//     seviye atlamayı gerçekten uygulayan client-side sonlandırma adımıdır,
//     bu projenin lig sezonu devrinde zaten kullandığı aynı "client kontrol
//     eder ve bir sonraki ziyarette sonlandırır" deseni.
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:tactic_master/core/time_rush.dart';

import '../domain/models/club_facilities.dart';
import '../domain/models/facility_type.dart';

class InsufficientFacilityBalanceException implements Exception {}

class FacilityMaxLevelException implements Exception {}

class FacilityAlreadyUpgradingException implements Exception {}

class FacilityNotUpgradingException implements Exception {}

class FacilityRepository {
  FacilityRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Stream<ClubFacilities> watchFacilities(String clubId) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('facilities')
        .doc('current')
        .snapshots()
        .map((doc) => ClubFacilities.fromFirestore(doc.data()));
  }

  Future<void> startUpgrade(String clubId, FacilityType type) async {
    final clubRef = _firestore.collection('clubs').doc(clubId);
    final facilitiesRef = clubRef.collection('facilities').doc('current');
    final walletRef = clubRef.collection('wallet').doc('current');
    final walletField = type.currency == FacilityCurrency.diamonds ? 'diamonds' : 'softCurrency';

    await _firestore.runTransaction((transaction) async {
      final [facilitiesSnap, walletSnap] = await Future.wait([
        transaction.get(facilitiesRef),
        transaction.get(walletRef),
      ]);
      final facilities = ClubFacilities.fromFirestore(facilitiesSnap.data());
      if (facilities.isUpgrading(type)) throw FacilityAlreadyUpgradingException();
      final cost = facilities.costToUpgrade(type);
      if (cost == null) throw FacilityMaxLevelException();

      final balance = (walletSnap.data()?[walletField] as num?)?.toInt() ?? 0;
      if (balance < cost) throw InsufficientFacilityBalanceException();

      final completesAt = DateTime.now().add(type.upgradeDuration(facilities.levelOf(type)));

      transaction.set(
        walletRef,
        {walletField: balance - cost},
        SetOptions(merge: true),
      );
      transaction.set(
        facilitiesRef,
        facilities.withPendingUpgrade(type, completesAt).toFirestoreMap(),
      );
    });
  }

  /// EN: Applies the level-up for any facility whose pending upgrade has
  /// already completed (by wall-clock time) — see this file's header for
  /// why this must be called opportunistically rather than by a server
  /// timer.
  /// TR: Bekleyen yükseltmesi (gerçek zamanla) zaten tamamlanmış herhangi
  /// bir tesis için seviye atlamayı uygular — bunun neden bir sunucu
  /// zamanlayıcısı yerine fırsatçı şekilde çağrılması gerektiği için bu
  /// dosyanın başlığına bakın.
  Future<void> resolveDueUpgrades(String clubId) async {
    final facilitiesRef =
        _firestore.collection('clubs').doc(clubId).collection('facilities').doc('current');

    // EN: A plain read-then-write rather than a transaction — a single
    //     document, no currency involved (see FacilityType.baseCost's
    //     header for why the wallet debit already happened back in
    //     startUpgrade), and no concurrent writer to race against in this
    //     single-player game (same reasoning SquadRepository/
    //     ClubStatsRepository already rely on elsewhere in this project).
    // TR: Bir transaction yerine düz oku-sonra-yaz — tek bir doküman,
    //     hiçbir para birimi dahil değil (wallet düşümünün zaten
    //     startUpgrade'de neden gerçekleştiği için FacilityType.baseCost'un
    //     başlığına bakın), ve bu tek oyunculu oyunda yarışacak eşzamanlı
    //     bir yazıcı yok (bu projede başka yerde SquadRepository/
    //     ClubStatsRepository'nin zaten dayandığı aynı gerekçe).
    final snap = await facilitiesRef.get();
    var facilities = ClubFacilities.fromFirestore(snap.data());
    final now = DateTime.now();
    var changed = false;

    for (final type in FacilityType.values) {
      final completesAt = facilities.pendingUpgradeCompletesAt[type];
      if (completesAt != null && !now.isBefore(completesAt)) {
        facilities = facilities
            .withLevel(type, facilities.levelOf(type) + 1)
            .withPendingUpgrade(type, null);
        changed = true;
      }
    }

    if (changed) {
      await facilitiesRef.set(facilities.toFirestoreMap());
    }
  }

  Future<void> rushWithDiamonds(String clubId, FacilityType type) async {
    final clubRef = _firestore.collection('clubs').doc(clubId);
    final facilitiesRef = clubRef.collection('facilities').doc('current');
    final walletRef = clubRef.collection('wallet').doc('current');

    await _firestore.runTransaction((transaction) async {
      final [facilitiesSnap, walletSnap] = await Future.wait([
        transaction.get(facilitiesRef),
        transaction.get(walletRef),
      ]);
      final facilities = ClubFacilities.fromFirestore(facilitiesSnap.data());
      final completesAt = facilities.pendingUpgradeCompletesAt[type];
      if (completesAt == null) throw FacilityNotUpgradingException();

      final remaining = completesAt.difference(DateTime.now());
      final cost = diamondsToRush(remaining);
      final balance = (walletSnap.data()?['diamonds'] as num?)?.toInt() ?? 0;
      if (balance < cost) throw InsufficientFacilityBalanceException();

      transaction.set(walletRef, {'diamonds': balance - cost}, SetOptions(merge: true));
      transaction.set(
        facilitiesRef,
        facilities.withLevel(type, facilities.levelOf(type) + 1).withPendingUpgrade(type, null).toFirestoreMap(),
      );
    });
  }

  /// EN: Placeholder "watch an ad to finish instantly" action — see
  /// lib/core/time_rush.dart's [kAdsEnabled] header for why this is a free
  /// instant-complete for now rather than actually showing a rewarded ad.
  /// TR: Yer tutucu "anında bitirmek için reklam izle" aksiyonu — bunun
  /// şimdilik gerçekten ödüllü bir reklam göstermek yerine neden ücretsiz,
  /// anında tamamlama olduğu için lib/core/time_rush.dart'ın [kAdsEnabled]
  /// başlığına bakın.
  Future<void> rushWithAd(String clubId, FacilityType type) async {
    final facilitiesRef =
        _firestore.collection('clubs').doc(clubId).collection('facilities').doc('current');

    // EN/TR: Plain read-then-write, not a transaction — see
    // resolveDueUpgrades' comment above for why (single document, no
    // currency, no concurrent writer in this single-player game).
    final snap = await facilitiesRef.get();
    final facilities = ClubFacilities.fromFirestore(snap.data());
    if (!facilities.isUpgrading(type)) throw FacilityNotUpgradingException();

    await facilitiesRef.set(
      facilities.withLevel(type, facilities.levelOf(type) + 1).withPendingUpgrade(type, null).toFirestoreMap(),
    );
  }
}
