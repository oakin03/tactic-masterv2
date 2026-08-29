// EN: Read-only client mirror of a top-level tournamentSeasons/{seasonId}
//     document (Faz 19 — see workers/src/tournament.ts's header for the
//     full schema/lifecycle this reflects). The client never writes this
//     document — it's entirely Worker-authoritative (see firestore.rules'
//     tournamentSeasons block) — so, unlike most domain models in this
//     codebase, there is deliberately no toFirestoreMap here.
// TR: Üst seviye bir tournamentSeasons/{seasonId} dokümanının salt okunur
//     client aynası (Faz 19 — bunun yansıttığı tam şema/yaşam döngüsü için
//     workers/src/tournament.ts'in başlığına bakın). Client bu dokümanı
//     asla yazmaz — tamamen Worker-authoritative'dir (bkz. firestore.rules'
//     tournamentSeasons bloğu) — bu yüzden, bu koddaki çoğu domain
//     modelinin aksine, burada bilerek bir toFirestoreMap yoktur.
import 'package:cloud_firestore/cloud_firestore.dart';

enum TournamentSeasonStatus {
  registration('registration'),
  active('active'),
  finished('finished');

  const TournamentSeasonStatus(this.code);
  final String code;

  static TournamentSeasonStatus fromCode(String code) {
    return TournamentSeasonStatus.values.firstWhere(
      (s) => s.code == code,
      orElse: () => throw ArgumentError('Unknown TournamentSeasonStatus code: $code'),
    );
  }
}

class TournamentSeason {
  const TournamentSeason({
    required this.id,
    required this.status,
    required this.registrationOpensAt,
    required this.registrationClosesAt,
    required this.bracketSize,
    required this.currentRound,
    required this.roundScheduleAt,
    this.winnerId,
    this.winnerName,
    this.runnerUpId,
    this.runnerUpName,
  });

  factory TournamentSeason.fromFirestore(String id, Map<String, dynamic> data) {
    return TournamentSeason(
      id: id,
      status: TournamentSeasonStatus.fromCode(data['status'] as String),
      registrationOpensAt: (data['registrationOpensAt'] as Timestamp).toDate(),
      registrationClosesAt: (data['registrationClosesAt'] as Timestamp).toDate(),
      bracketSize: (data['bracketSize'] as num?)?.toInt() ?? 0,
      currentRound: (data['currentRound'] as num?)?.toInt() ?? 0,
      roundScheduleAt: (data['roundScheduleAt'] as List<dynamic>?)
              ?.map((t) => (t as Timestamp).toDate())
              .toList() ??
          const [],
      winnerId: data['winnerId'] as String?,
      winnerName: data['winnerName'] as String?,
      runnerUpId: data['runnerUpId'] as String?,
      runnerUpName: data['runnerUpName'] as String?,
    );
  }

  final String id;
  final TournamentSeasonStatus status;
  final DateTime registrationOpensAt;
  final DateTime registrationClosesAt;
  final int bracketSize;
  final int currentRound;
  final List<DateTime> roundScheduleAt;
  final String? winnerId;
  final String? winnerName;
  final String? runnerUpId;
  final String? runnerUpName;

  int get totalRounds => roundScheduleAt.length;

  /// EN: The scheduled kickoff time for [currentRound], or null once every
  /// round has been resolved (currentRound has advanced past the schedule).
  /// TR: [currentRound] için programlanmış kickoff zamanı, ya da her tur
  /// çözüldükten sonra null (currentRound programın ötesine geçtiğinde).
  DateTime? get currentRoundKickoffAt {
    if (currentRound < 1 || currentRound > roundScheduleAt.length) return null;
    return roundScheduleAt[currentRound - 1];
  }
}
