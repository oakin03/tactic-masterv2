// EN: A trophy cabinet entry (project doc section 8.1): one per league TYPE
//     (not per level within it — e.g. a single "Bronze Kupası" regardless of
//     whether it was won at Bronze 5 or Bronze 1), plus a separate entry for
//     the online tournament. Offline and online win counts are tracked
//     separately (project doc section 8.2); a trophy with zero of both is
//     not shown.
// TR: Bir kupa dolabı girdisi (proje dokümanı bölüm 8.1): lig SEVİYESİ değil
//     lig TÜRÜ başına bir tane (örn. Bronze 5'te de Bronze 1'de de
//     kazanılsa tek bir "Bronze Kupası"), artı online turnuva için ayrı bir
//     girdi. Offline ve online kazanma sayıları ayrı tutulur (proje
//     dokümanı bölüm 8.2); ikisi de sıfır olan bir kupa gösterilmez.
enum TrophyId {
  bronze('bronze'),
  silver('silver'),
  gold('gold'),
  platinum('platinum'),
  onlineTournament('online_tournament');

  const TrophyId(this.code);

  final String code;
}

class Trophy {
  const Trophy({
    required this.id,
    required this.offlineCount,
    required this.onlineCount,
  });

  factory Trophy.fromFirestore(TrophyId id, Map<String, dynamic>? data) {
    return Trophy(
      id: id,
      offlineCount: data?['offlineCount'] as int? ?? 0,
      onlineCount: data?['onlineCount'] as int? ?? 0,
    );
  }

  final TrophyId id;
  final int offlineCount;
  final int onlineCount;

  bool get isEarned => offlineCount > 0 || onlineCount > 0;
}
