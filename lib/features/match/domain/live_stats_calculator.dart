// EN: Derives the stats to display at a given minute of a live match from
//     the pre-simulated final MatchStats (project doc section 4 — "stats
//     update throughout the match"). Count-based stats (shots, corners,
//     fouls, offside, xG) are scaled by elapsed-time progress since the
//     match engine doesn't model a discrete event for each of them; cards
//     use the actual revealed-event count instead of scaling, so they stay
//     consistent with the Saha tab's event ticker. Possession is a share,
//     not a running count, so it's shown at its final value throughout —
//     a deliberate placeholder simplification, not a full time-series model.
// TR: Ön-simüle edilmiş nihai MatchStats'tan, canlı bir maçın belirli bir
//     dakikasında gösterilecek istatistikleri türetir (proje dokümanı bölüm
//     4 — "istatistikler maç boyunca güncellenecek"). Sayım bazlı
//     istatistikler (şut, korner, faul, ofsayt, xG) geçen zaman oranına göre
//     ölçeklenir çünkü maç motoru bunların her biri için ayrık bir olay
//     modellemiyor; kartlar ölçeklenmek yerine gerçek açığa çıkan olay
//     sayısını kullanır, böylece Saha sekmesinin olay akışıyla tutarlı
//     kalır. Top hakimiyeti sayan değil paylaşan bir istatistik olduğundan
//     baştan sona nihai değeriyle gösterilir — bu kasıtlı bir yer tutucu
//     sadeleştirmedir, tam bir zaman serisi modeli değildir.
import 'models/match_event.dart';
import 'models/match_result.dart';
import 'models/match_stats.dart';

MatchStats liveStatsAt(MatchResult result, int currentMinute) {
  final progress = (currentMinute / 90).clamp(0.0, 1.0);

  int cardCountOf(MatchSide side, MatchEventType type) => result.events
      .where((e) => e.minute <= currentMinute && e.side == side && e.type == type)
      .length;

  TeamMatchStats scale(TeamMatchStats stats, MatchSide side) {
    return TeamMatchStats(
      possession: stats.possession,
      shots: (stats.shots * progress).round(),
      shotsOnTarget: (stats.shotsOnTarget * progress).round(),
      xg: double.parse((stats.xg * progress).toStringAsFixed(2)),
      fouls: (stats.fouls * progress).round(),
      yellowCards: cardCountOf(side, MatchEventType.yellowCard),
      redCards: cardCountOf(side, MatchEventType.redCard),
      offside: (stats.offside * progress).round(),
      corners: (stats.corners * progress).round(),
    );
  }

  return MatchStats(
    home: scale(result.stats.home, MatchSide.home),
    away: scale(result.stats.away, MatchSide.away),
  );
}
