// EN: A single in-match event (goal or card) at a given minute, used both
//     for the live pitch ticker (Phase 4) and the fixture detail "Genel
//     Bakış" minute-by-minute event list (project doc section 5.2, built in
//     Phase 6 — this model is shared groundwork). [playerId] (Faz 12,
//     nullable/backward-compatible) is the squad player document id when the
//     event's side is the player's own club — it's null for the opponent
//     side (whose ephemeral 'opponent_N' ids aren't real Firestore docs) and
//     for any event saved before Faz 12 added this field, so
//     [MatchEvent.fromMap] must tolerate a missing key.
// TR: Belirli bir dakikada gerçekleşen tek bir maç olayı (gol veya kart);
//     hem canlı saha akışında (Faz 4) hem fikstür detayının "Genel Bakış"
//     dakika dakika olay listesinde (proje dokümanı bölüm 5.2, Faz 6'da
//     inşa edilecek — bu model paylaşılan bir temel) kullanılır. [playerId]
//     (Faz 12, nullable/geriye uyumlu), olayın tarafı oyuncunun kendi
//     kulübüyse kadro oyuncusu doküman id'sidir — rakip taraf için null'dur
//     (geçici 'opponent_N' id'leri gerçek Firestore dokümanı değildir) ve
//     Faz 12'den önce kaydedilmiş herhangi bir olay için de null'dur, bu
//     yüzden [MatchEvent.fromMap] eksik bir anahtara tolerans göstermeli.
enum MatchEventType {
  goal('goal'),
  yellowCard('yellow_card'),
  redCard('red_card');

  const MatchEventType(this.code);

  final String code;

  static MatchEventType fromCode(String code) {
    return MatchEventType.values.firstWhere(
      (type) => type.code == code,
      orElse: () => throw ArgumentError('Unknown MatchEventType code: $code'),
    );
  }
}

enum MatchSide {
  home('home'),
  away('away');

  const MatchSide(this.code);

  final String code;

  static MatchSide fromCode(String code) {
    return MatchSide.values.firstWhere(
      (side) => side.code == code,
      orElse: () => throw ArgumentError('Unknown MatchSide code: $code'),
    );
  }
}

class MatchEvent {
  const MatchEvent({
    required this.minute,
    required this.type,
    required this.side,
    required this.playerName,
    this.playerId,
  });

  factory MatchEvent.fromMap(Map<String, dynamic> map) {
    return MatchEvent(
      minute: map['minute'] as int,
      type: MatchEventType.fromCode(map['type'] as String),
      side: MatchSide.fromCode(map['side'] as String),
      playerName: map['playerName'] as String,
      playerId: map['playerId'] as String?,
    );
  }

  final int minute;
  final MatchEventType type;
  final MatchSide side;
  final String playerName;
  final String? playerId;

  Map<String, dynamic> toMap() => {
        'minute': minute,
        'type': type.code,
        'side': side.code,
        'playerName': playerName,
        'playerId': playerId,
      };
}
