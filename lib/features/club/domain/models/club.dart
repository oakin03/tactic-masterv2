// EN: Immutable domain model for a club, mirroring the top-level
//     clubs/{clubId} document in Firestore (project plan section 2). 1 user
//     = 1 club, so clubId always equals the owner's uid. Hand-written (not
//     freezed) — see the identical note in player.dart for why.
// TR: Bir kulüp için immutable domain modeli, Firestore'daki üst seviye
//     clubs/{clubId} dokümanını yansıtır (proje planı bölüm 2). 1 kullanıcı
//     = 1 kulüp olduğundan clubId her zaman sahibinin uid'sine eşittir. Elle
//     yazılmıştır (freezed değil) — nedeni için player.dart'taki aynı nota
//     bakın.
import 'league_type.dart';

class Club {
  const Club({
    required this.id,
    required this.name,
    required this.leagueType,
    required this.leagueLevel,
  });

  factory Club.fromFirestore(String id, Map<String, dynamic> data) {
    final league = data['currentLeague'] as Map<String, dynamic>;
    return Club(
      id: id,
      name: data['name'] as String,
      leagueType: LeagueType.fromCode(league['type'] as String),
      leagueLevel: league['level'] as int,
    );
  }

  final String id;
  final String name;
  final LeagueType leagueType;
  final int leagueLevel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Club &&
        other.id == id &&
        other.name == name &&
        other.leagueType == leagueType &&
        other.leagueLevel == leagueLevel;
  }

  @override
  int get hashCode => Object.hash(id, name, leagueType, leagueLevel);

  @override
  String toString() =>
      'Club(id: $id, name: $name, league: ${leagueType.code} $leagueLevel)';
}
