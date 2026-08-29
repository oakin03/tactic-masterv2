// EN: Read-only client mirror of one document under
//     tournamentSeasons/{seasonId}/registrations/{clubId} (Faz 19). Written
//     only by the Worker's POST /tournament/register — the client just
//     reads its own registration doc (firestore.rules scopes read to
//     request.auth.uid == clubId) to know "am I registered this cycle".
// TR: tournamentSeasons/{seasonId}/registrations/{clubId} altındaki bir
//     dokümanın salt okunur client aynası (Faz 19). Sadece Worker'ın POST
//     /tournament/register'ı tarafından yazılır — client sadece "bu döngüde
//     kayıtlı mıyım"ı bilmek için kendi kayıt dokümanını okur
//     (firestore.rules okumayı request.auth.uid == clubId'ye kapsar).
import 'package:cloud_firestore/cloud_firestore.dart';

class TournamentRegistration {
  const TournamentRegistration({
    required this.clubName,
    required this.squadAverageRating,
    required this.registeredAt,
  });

  factory TournamentRegistration.fromFirestore(Map<String, dynamic> data) {
    return TournamentRegistration(
      clubName: data['clubName'] as String,
      squadAverageRating: (data['squadAverageRating'] as num).toInt(),
      registeredAt: (data['registeredAt'] as Timestamp).toDate(),
    );
  }

  final String clubName;
  final int squadAverageRating;
  final DateTime registeredAt;
}
