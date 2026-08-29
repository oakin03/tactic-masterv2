// EN: Read-only client mirror of one document under
//     tournamentSeasons/{seasonId}/matches/{matchId} (Faz 19 — see
//     workers/src/tournament.ts's header for the full schema this
//     reflects). clubAId/clubBId hold either a real club's uid or a
//     synthetic bot id (see [clubAIsBot]/[clubBIsBot]); winnerId is null
//     until the Worker resolves this round. Never written by the client —
//     see firestore.rules' tournamentSeasons/matches block — so there is
//     deliberately no toFirestoreMap here.
// TR: tournamentSeasons/{seasonId}/matches/{matchId} altındaki bir
//     dokümanın salt okunur client aynası (Faz 19 — bunun yansıttığı tam
//     şema için workers/src/tournament.ts'in başlığına bakın). clubAId/
//     clubBId ya gerçek bir kulübün uid'sini ya da sentetik bir bot id'sini
//     tutar (bkz. [clubAIsBot]/[clubBIsBot]); winnerId, Worker bu turu
//     çözene kadar null'dur. Client tarafından asla yazılmaz — bkz.
//     firestore.rules'ın tournamentSeasons/matches bloğu — bu yüzden burada
//     bilerek bir toFirestoreMap yoktur.
import 'package:cloud_firestore/cloud_firestore.dart';

class TournamentMatch {
  const TournamentMatch({
    required this.id,
    required this.round,
    required this.slot,
    required this.clubAId,
    required this.clubAName,
    required this.clubAIsBot,
    required this.clubBId,
    required this.clubBName,
    required this.clubBIsBot,
    this.winnerId,
    this.winnerName,
    this.homeScore,
    this.awayScore,
    this.playedAt,
  });

  factory TournamentMatch.fromFirestore(String id, Map<String, dynamic> data) {
    return TournamentMatch(
      id: id,
      round: (data['round'] as num).toInt(),
      slot: (data['slot'] as num).toInt(),
      clubAId: data['clubAId'] as String,
      clubAName: data['clubAName'] as String,
      clubAIsBot: data['clubAIsBot'] as bool? ?? false,
      clubBId: data['clubBId'] as String,
      clubBName: data['clubBName'] as String,
      clubBIsBot: data['clubBIsBot'] as bool? ?? false,
      winnerId: data['winnerId'] as String?,
      winnerName: data['winnerName'] as String?,
      homeScore: (data['homeScore'] as num?)?.toInt(),
      awayScore: (data['awayScore'] as num?)?.toInt(),
      playedAt: (data['playedAt'] as Timestamp?)?.toDate(),
    );
  }

  final String id;
  final int round;
  final int slot;
  final String clubAId;
  final String clubAName;
  final bool clubAIsBot;
  final String clubBId;
  final String clubBName;
  final bool clubBIsBot;
  final String? winnerId;
  final String? winnerName;
  final int? homeScore;
  final int? awayScore;
  final DateTime? playedAt;

  bool get isPlayed => winnerId != null;

  /// EN: The other side's display name from [myClubId]'s point of view —
  /// callers should only ask this when [myClubId] is actually one of the
  /// two sides.
  /// TR: [myClubId]'nin bakış açısından diğer tarafın görünen adı —
  /// çağıranlar bunu sadece [myClubId] gerçekten iki taraftan biriyken
  /// sormalı.
  String opponentNameFor(String myClubId) => myClubId == clubAId ? clubBName : clubAName;

  bool opponentIsBotFor(String myClubId) => myClubId == clubAId ? clubBIsBot : clubAIsBot;

  bool? didWinFor(String myClubId) {
    if (winnerId == null) return null;
    return winnerId == myClubId;
  }
}
