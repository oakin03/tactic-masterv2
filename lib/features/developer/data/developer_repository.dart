// EN: Faz 15 — self-testing helpers for the developer/debug page. Every
//     write here targets a field that was ALREADY client-writable before
//     this file existed (softCurrency, clubs/{clubId}.currentLeague) — see
//     this feature's DeveloperScreen for why diamonds are deliberately NOT
//     grantable from here, even though the project plan's original wording
//     imagined a debug-only diamond grant.
// TR: Faz 15 — geliştirici/debug sayfası için kendine test yardımcıları.
//     Buradaki her yazma, bu dosya var olmadan ÖNCE de zaten client
//     tarafından yazılabilir olan bir alanı hedefler (softCurrency,
//     clubs/{clubId}.currentLeague) — proje planının orijinal ifadesi
//     debug-only bir elmas verme hayal etse de, elmasın burada bilerek
//     neden VERİLEMEDİĞİ için bu feature'ın DeveloperScreen'ine bakın.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../club/domain/models/league_type.dart';

class DeveloperRepository {
  DeveloperRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<void> grantSoftCurrency(String clubId, int amount) {
    return _firestore
        .collection('clubs')
        .doc(clubId)
        .collection('wallet')
        .doc('current')
        .set({'softCurrency': FieldValue.increment(amount)}, SetOptions(merge: true));
  }

  /// EN: Overwrites clubs/{clubId}.currentLeague directly — bypassing the
  /// normal promotion/relegation flow entirely, for quickly testing a
  /// specific league without playing 30 matches to get there. The caller
  /// is responsible for also calling LeagueSeasonService.ensureSeasonExists
  /// with the same type/level right after, so a mismatched leftover season
  /// gets regenerated (that method already detects the mismatch and
  /// regenerates on its own — see its header comment).
  /// TR: clubs/{clubId}.currentLeague'i doğrudan üzerine yazar — normal
  /// terfi/küme düşme akışını tamamen atlayarak, oraya ulaşmak için 30 maç
  /// oynamadan belirli bir ligi hızlıca test etmek için. Çağıran, hemen
  /// ardından aynı tip/seviye ile LeagueSeasonService.ensureSeasonExists'i
  /// de çağırmaktan sorumludur, böylece uyumsuz kalan bir sezon yeniden
  /// üretilir (o metot uyumsuzluğu zaten kendi başına tespit edip yeniden
  /// üretir — bkz. başlık yorumu).
  Future<void> setLeague(String clubId, {required LeagueType type, required int level}) {
    return _firestore.collection('clubs').doc(clubId).update({
      'currentLeague': {'type': type.code, 'level': level},
    });
  }
}
