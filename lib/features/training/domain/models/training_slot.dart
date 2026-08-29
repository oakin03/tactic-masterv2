// EN: One occupied training slot (Faz 18, project owner spec: "antrenman
//     bölümü eklemeni istiyorum 4 antrenman kutucuğu olacak buralara
//     oyuncular yerleştirebileceğiz"): which player is training, and when
//     the session started/completes. An empty slot simply has no entry in
//     [ClubTraining.slots] — mirroring how Lineup represents "no player
//     here" as a missing map key rather than a null placeholder.
// TR: Dolu bir antrenman kutucuğu (Faz 18, proje sahibi talimatı: "antrenman
//     bölümü eklemeni istiyorum 4 antrenman kutucuğu olacak buralara
//     oyuncular yerleştirebileceğiz"): hangi oyuncunun antrenman yaptığı ve
//     seansın ne zaman başladığı/bittiği. Boş bir kutucuğun
//     [ClubTraining.slots]'ta hiç kaydı yoktur — Lineup'ın "burada oyuncu
//     yok"u null bir yer tutucu yerine eksik bir map anahtarı olarak temsil
//     etmesiyle aynı.
class TrainingSlot {
  const TrainingSlot({
    required this.playerId,
    required this.startedAt,
    required this.completesAt,
  });

  factory TrainingSlot.fromFirestore(Map<String, dynamic> data) {
    return TrainingSlot(
      playerId: data['playerId'] as String,
      startedAt: DateTime.fromMillisecondsSinceEpoch((data['startedAt'] as num).toInt()),
      completesAt: DateTime.fromMillisecondsSinceEpoch((data['completesAt'] as num).toInt()),
    );
  }

  final String playerId;
  final DateTime startedAt;
  final DateTime completesAt;

  bool get isDue => !DateTime.now().isBefore(completesAt);

  Duration get remaining {
    final diff = completesAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Map<String, dynamic> toFirestoreMap() => {
        'playerId': playerId,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'completesAt': completesAt.millisecondsSinceEpoch,
      };
}
