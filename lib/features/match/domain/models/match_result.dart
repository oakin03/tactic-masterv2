// EN: The complete outcome of one simulated offline match — final score,
//     the chronological event list and the per-team stats — mirroring a
//     document under clubs/{clubId}/offlineLeagueHistory/{type}_{level}/
//     matches/{matchId} (project plan section 2).
// TR: Simüle edilmiş bir offline maçın tam sonucu — final skor, kronolojik
//     olay listesi ve takım bazlı istatistikler — clubs/{clubId}/
//     offlineLeagueHistory/{type}_{level}/matches/{matchId} altındaki bir
//     dokümanı yansıtır (proje planı bölüm 2).
import 'package:cloud_firestore/cloud_firestore.dart';

import 'match_event.dart';
import 'match_stats.dart';

class MatchResult {
  const MatchResult({
    required this.opponentName,
    required this.homeScore,
    required this.awayScore,
    required this.events,
    required this.stats,
    required this.playedAt,
  });

  factory MatchResult.fromFirestore(Map<String, dynamic> data) {
    return MatchResult(
      opponentName: data['opponentName'] as String,
      homeScore: data['homeScore'] as int,
      awayScore: data['awayScore'] as int,
      events: (data['events'] as List<dynamic>)
          .map((e) => MatchEvent.fromMap(e as Map<String, dynamic>))
          .toList(),
      stats: MatchStats.fromMap(data['stats'] as Map<String, dynamic>),
      playedAt: (data['playedAt'] as Timestamp).toDate(),
    );
  }

  final String opponentName;
  final int homeScore;
  final int awayScore;
  final List<MatchEvent> events;
  final MatchStats stats;
  final DateTime playedAt;

  Map<String, dynamic> toFirestoreMap() => {
        'opponentName': opponentName,
        'homeScore': homeScore,
        'awayScore': awayScore,
        'events': events.map((e) => e.toMap()).toList(),
        'stats': stats.toMap(),
        'playedAt': Timestamp.fromDate(playedAt),
      };
}
