// EN: The full package saved to clubs/{clubId}/identity/current — a crest
//     plus independent home/away kits. See club_identity_repository.dart
//     for why this is a freely-rewritable document (not a one-time-only
//     write like the club name) — the project owner is considering a paid
//     "change crest/kit" shop feature later, so nothing here or in
//     firestore.rules assumes this can only ever be written once.
// TR: clubs/{clubId}/identity/current'a kaydedilen tam paket — bir amblem
//     artı bağımsız ev sahibi/deplasman formaları. Bunun neden serbestçe
//     yeniden yazılabilir bir doküman olduğu için (kulüp adı gibi bir
//     kerelik bir yazma değil) bkz. club_identity_repository.dart — proje
//     sahibi ileride ücretli bir "amblem/forma değiştir" mağaza özelliği
//     düşünüyor, bu yüzden burada ya da firestore.rules'da bunun sadece
//     bir kez yazılabileceğini varsayan hiçbir şey yok.
import 'club_crest.dart';
import 'club_kit.dart';

class ClubIdentity {
  const ClubIdentity({
    required this.crest,
    required this.homeKit,
    required this.awayKit,
  });

  factory ClubIdentity.initial() => ClubIdentity(
        crest: ClubCrest.initial(),
        homeKit: ClubKit.initialHome(),
        awayKit: ClubKit.initialAway(),
      );

  factory ClubIdentity.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return ClubIdentity.initial();
    return ClubIdentity(
      crest: ClubCrest.fromFirestore(data['crest'] as Map<String, dynamic>),
      homeKit: ClubKit.fromFirestore(data['homeKit'] as Map<String, dynamic>),
      awayKit: ClubKit.fromFirestore(data['awayKit'] as Map<String, dynamic>),
    );
  }

  final ClubCrest crest;
  final ClubKit homeKit;
  final ClubKit awayKit;

  ClubIdentity copyWith({ClubCrest? crest, ClubKit? homeKit, ClubKit? awayKit}) {
    return ClubIdentity(
      crest: crest ?? this.crest,
      homeKit: homeKit ?? this.homeKit,
      awayKit: awayKit ?? this.awayKit,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'crest': crest.toFirestoreMap(),
        'homeKit': homeKit.toFirestoreMap(),
        'awayKit': awayKit.toFirestoreMap(),
      };
}
