// EN: Static daily-login reward catalog (Faz 18, project owner spec:
//     "anasayfaya günlük ödül ekleyeceğiz bu günlük ödül yine reklamla
//     olacak ama şimdilik yine reklam devre dışı. 3 veya 5 ödül olacak son
//     ödül paket olacak, paket aşırı kaliteli bi paket olmayacak şansı
//     düşük olacak ama yeni oyuncu çıkacak bu paketten"). A [dailyRewardCycleLength]-day
//     cycle of currency rewards, capped by a guaranteed-but-modest player
//     pack on the last day — [dailyPackTiers] is deliberately its own,
//     league-independent rarity table (unlike pack_catalog.dart's
//     packOddsByLeague) so a Platinum club's free daily pack doesn't quietly
//     become as strong as a paid one; it stays a low-odds, mostly-Bronze-
//     tier roll regardless of the club's own league. Hardcoded Dart
//     constants rather than a Firestore collection, same reasoning as
//     pack_catalog.dart's header (no Cloud Functions in this project, so
//     nothing is actually hidden from a decompiled client either way).
// TR: Statik günlük giriş ödülü kataloğu (Faz 18, proje sahibi talimatı:
//     "anasayfaya günlük ödül ekleyeceğiz bu günlük ödül yine reklamla
//     olacak ama şimdilik yine reklam devre dışı. 3 veya 5 ödül olacak son
//     ödül paket olacak, paket aşırı kaliteli bi paket olmayacak şansı
//     düşük olacak ama yeni oyuncu çıkacak bu paketten"). Son günde
//     garantili ama mütevazı bir oyuncu paketiyle biten [dailyRewardCycleLength]
//     günlük bir para birimi ödülü döngüsü — [dailyPackTiers] bilerek kendi
//     başına, ligden bağımsız bir nadirlik tablosudur (pack_catalog.dart'ın
//     packOddsByLeague'inin aksine), böylece bir Platin kulübünün ücretsiz
//     günlük paketi sessizce ücretli bir paket kadar güçlü hale gelmez;
//     kulübün kendi ligi ne olursa olsun düşük şanslı, çoğunlukla Bronz
//     seviyeli bir zar olarak kalır. Bir Firestore koleksiyonu yerine sabit
//     Dart sabitleri, pack_catalog.dart'ın başlığıyla aynı gerekçe (bu
//     projede Cloud Functions yok, bu yüzden decompile edilmiş bir
//     client'tan gerçekte gizlenen bir şey zaten yok).
import '../../shop/domain/pack_catalog.dart';

const dailyRewardCycleLength = 5;

class DailyRewardEntry {
  const DailyRewardEntry({this.softCurrency = 0, this.diamonds = 0, this.isPack = false});

  final int softCurrency;
  final int diamonds;
  final bool isPack;
}

const dailyRewardCatalog = <DailyRewardEntry>[
  DailyRewardEntry(softCurrency: 50),
  DailyRewardEntry(softCurrency: 90),
  DailyRewardEntry(diamonds: 5),
  DailyRewardEntry(softCurrency: 150),
  DailyRewardEntry(isPack: true),
];

const dailyPackTiers = <RarityTier>[
  RarityTier(weight: 80, minOverall: 50, maxOverall: 62),
  RarityTier(weight: 17, minOverall: 63, maxOverall: 70),
  RarityTier(weight: 3, minOverall: 71, maxOverall: 78),
];
