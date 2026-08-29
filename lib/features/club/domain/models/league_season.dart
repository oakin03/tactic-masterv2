// EN: Immutable domain models mirroring clubs/{clubId}/leagueSeason/current
//     (Faz 11 — replaces the old win-count promotion placeholder with a
//     real round-robin season). A season has 16 teams (the club plus 15
//     rivals, see league_season_service.dart's header for how those are
//     picked) and 30 rounds (double round-robin, see
//     round_robin_scheduler.dart) — every round has size/2=8 fixtures
//     covering all 16 teams, of which exactly one involves the player's
//     club. [standings] is keyed by team name and updated after every
//     round (the player's own match plus the 7 AI-vs-AI matches simulated
//     alongside it).
// TR: clubs/{clubId}/leagueSeason/current dokümanını yansıtan immutable
//     domain modelleri (Faz 11 — eski galibiyet-sayısı terfi yer
//     tutucusunun yerini gerçek bir round-robin sezonu alıyor). Bir sezon
//     16 takıma sahiptir (kulüp artı 15 rakip, bunların nasıl seçildiği
//     için bkz. league_season_service.dart'ın başlık yorumu) ve 30 tur
//     (çift devreli round-robin, bkz. round_robin_scheduler.dart) — her
//     tur 16 takımın tamamını kapsayan boyut/2=8 fikstüre sahiptir, bunun
//     tam biri oyuncunun kulübünü içerir. [standings] takım adına göre
//     anahtarlanır ve her turdan sonra güncellenir (oyuncunun kendi maçı
//     artı onunla birlikte simüle edilen 7 yapay zeka-yapay zeka maçı).
/// EN: How many teams at the top/bottom of the table move league at
/// season end (Faz 11, project doc: "üst 2 takım terfi, alt 2 takım küme
/// düşer"). A single shared constant so LeagueSeasonService's actual
/// settlement logic and StandingsTable's promotion/relegation-zone
/// coloring can never silently drift apart.
/// TR: Sezon sonunda tablonun üstünde/altında kaç takımın lig
/// değiştirdiği (Faz 11, proje dokümanı: "üst 2 takım terfi, alt 2 takım
/// küme düşer"). LeagueSeasonService'in gerçek sonuçlandırma mantığı ile
/// StandingsTable'ın terfi/küme düşme bölgesi renklendirmesinin asla
/// sessizce birbirinden ayrışamaması için tek, paylaşılan bir sabit.
const leaguePromotionZoneSize = 2;
const leagueRelegationZoneSize = 2;

class LeaguePairing {
  const LeaguePairing({
    required this.home,
    required this.away,
    this.homeScore,
    this.awayScore,
    this.matchId,
  });

  factory LeaguePairing.fromMap(Map<String, dynamic> data) {
    return LeaguePairing(
      home: data['home'] as String,
      away: data['away'] as String,
      homeScore: (data['homeScore'] as num?)?.toInt(),
      awayScore: (data['awayScore'] as num?)?.toInt(),
      matchId: data['matchId'] as String?,
    );
  }

  final String home;
  final String away;
  final int? homeScore;
  final int? awayScore;

  /// EN: Set only for the player's own fixtures — the id of the detailed
  /// MatchResult doc under offlineLeagueHistory, so the fixtures screen can
  /// open a real detail view (events/stats). AI-vs-AI fixtures only ever
  /// get a score, never a detailed match, so this stays null for them.
  /// TR: Sadece oyuncunun kendi fikstürleri için ayarlanır —
  /// offlineLeagueHistory altındaki detaylı MatchResult dokümanının id'si,
  /// böylece fikstür ekranı gerçek bir detay görünümü (olaylar/
  /// istatistikler) açabilir. Yapay zeka-yapay zeka fikstürleri hiçbir
  /// zaman sadece bir skordan fazlasını almaz, hiçbir zaman detaylı bir
  /// maç almaz, bu yüzden onlar için bu null kalır.
  final String? matchId;

  bool get isPlayed => homeScore != null && awayScore != null;

  bool involves(String team) => home == team || away == team;

  LeaguePairing withResult({required int homeScore, required int awayScore, String? matchId}) {
    return LeaguePairing(
      home: home,
      away: away,
      homeScore: homeScore,
      awayScore: awayScore,
      matchId: matchId,
    );
  }

  Map<String, dynamic> toMap() => {
        'home': home,
        'away': away,
        if (homeScore != null) 'homeScore': homeScore,
        if (awayScore != null) 'awayScore': awayScore,
        if (matchId != null) 'matchId': matchId,
      };
}

class LeagueRound {
  const LeagueRound({required this.round, required this.fixtures});

  factory LeagueRound.fromMap(Map<String, dynamic> data) {
    return LeagueRound(
      round: (data['round'] as num).toInt(),
      fixtures: (data['fixtures'] as List<dynamic>)
          .map((f) => LeaguePairing.fromMap(f as Map<String, dynamic>))
          .toList(),
    );
  }

  final int round;
  final List<LeaguePairing> fixtures;

  bool get isPlayed => fixtures.every((f) => f.isPlayed);

  Map<String, dynamic> toMap() => {
        'round': round,
        'fixtures': fixtures.map((f) => f.toMap()).toList(),
      };
}

class TeamStanding {
  const TeamStanding({
    this.played = 0,
    this.won = 0,
    this.drawn = 0,
    this.lost = 0,
    this.goalsFor = 0,
    this.goalsAgainst = 0,
  });

  factory TeamStanding.fromMap(Map<String, dynamic> data) {
    return TeamStanding(
      played: (data['played'] as num?)?.toInt() ?? 0,
      won: (data['won'] as num?)?.toInt() ?? 0,
      drawn: (data['drawn'] as num?)?.toInt() ?? 0,
      lost: (data['lost'] as num?)?.toInt() ?? 0,
      goalsFor: (data['goalsFor'] as num?)?.toInt() ?? 0,
      goalsAgainst: (data['goalsAgainst'] as num?)?.toInt() ?? 0,
    );
  }

  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;

  int get points => won * 3 + drawn;
  int get goalDifference => goalsFor - goalsAgainst;

  TeamStanding withMatchResult({required int scored, required int conceded}) {
    return TeamStanding(
      played: played + 1,
      won: won + (scored > conceded ? 1 : 0),
      drawn: drawn + (scored == conceded ? 1 : 0),
      lost: lost + (scored < conceded ? 1 : 0),
      goalsFor: goalsFor + scored,
      goalsAgainst: goalsAgainst + conceded,
    );
  }

  Map<String, dynamic> toMap() => {
        'played': played,
        'won': won,
        'drawn': drawn,
        'lost': lost,
        'goalsFor': goalsFor,
        'goalsAgainst': goalsAgainst,
      };
}

class LeagueSeason {
  const LeagueSeason({
    required this.leagueTypeCode,
    required this.leagueLevel,
    required this.teams,
    required this.teamStrengths,
    required this.rounds,
    required this.standings,
  });

  factory LeagueSeason.fromFirestore(Map<String, dynamic> data) {
    final rawStrengths = data['teamStrengths'] as Map<String, dynamic>? ?? {};
    final rawStandings = data['standings'] as Map<String, dynamic>? ?? {};
    return LeagueSeason(
      leagueTypeCode: data['leagueType'] as String,
      leagueLevel: (data['leagueLevel'] as num).toInt(),
      teams: (data['teams'] as List<dynamic>).map((t) => t as String).toList(),
      teamStrengths: rawStrengths.map((name, rating) => MapEntry(name, (rating as num).toInt())),
      rounds: (data['rounds'] as List<dynamic>)
          .map((r) => LeagueRound.fromMap(r as Map<String, dynamic>))
          .toList(),
      standings: rawStandings.map(
        (name, standing) => MapEntry(name, TeamStanding.fromMap(standing as Map<String, dynamic>)),
      ),
    );
  }

  final String leagueTypeCode;
  final int leagueLevel;

  /// EN: All 16 club names for this season, index 0 always the player's
  /// club. Fixed for the whole season, even as the player's own club name
  /// could theoretically change — a season's field is a snapshot.
  /// TR: Bu sezon için 16 kulüp adının tamamı, index 0 her zaman oyuncunun
  /// kulübü. Tüm sezon boyunca sabit, oyuncunun kendi kulüp adı teorik
  /// olarak değişse bile — bir sezonun alanı bir anlık görüntüdür.
  final List<String> teams;

  /// EN: AI rival baseline overall rating, used by LeagueSeasonService to
  /// simulate the 7 non-player matches each round. Not present for the
  /// player's own club (their real squad rating is used instead).
  /// TR: LeagueSeasonService'in her tur oyuncu-dışı 7 maçı simüle etmek
  /// için kullandığı yapay zeka rakip taban rating'i. Oyuncunun kendi
  /// kulübü için mevcut değildir (onun yerine gerçek kadro rating'i
  /// kullanılır).
  final Map<String, int> teamStrengths;

  final List<LeagueRound> rounds;
  final Map<String, TeamStanding> standings;

  bool get isSeasonComplete => rounds.every((r) => r.isPlayed);

  /// EN: The first unplayed round's fixture involving the player's club
  /// (teams[0]), or null if the season is already complete.
  /// TR: Oyuncunun kulübünü (teams[0]) içeren ilk oynanmamış turun
  /// fikstürü, ya da sezon zaten tamamlandıysa null.
  (int round, LeaguePairing fixture)? get nextPlayerFixture {
    final playerClub = teams.first;
    for (final round in rounds) {
      if (round.isPlayed) continue;
      final fixture = round.fixtures.where((f) => f.involves(playerClub)).firstOrNull;
      if (fixture != null) return (round.round, fixture);
    }
    return null;
  }

  TeamStanding standingOf(String team) => standings[team] ?? const TeamStanding();

  /// EN: Standings sorted the way a real table is: points desc, then goal
  /// difference desc, then goals scored desc (project doc, Faz 11 — modeled
  /// after popular football sites' tables).
  /// TR: Gerçek bir puan tablosu gibi sıralanmış puan durumu: puan azalan,
  /// sonra averaj azalan, sonra atılan gol azalan (proje dokümanı, Faz 11 —
  /// popüler futbol sitelerinin tablolarından esinlenilmiştir).
  List<MapEntry<String, TeamStanding>> get sortedStandings {
    final entries = teams.map((team) => MapEntry(team, standings[team] ?? const TeamStanding())).toList();
    entries.sort((a, b) {
      final byPoints = b.value.points.compareTo(a.value.points);
      if (byPoints != 0) return byPoints;
      final byGoalDiff = b.value.goalDifference.compareTo(a.value.goalDifference);
      if (byGoalDiff != 0) return byGoalDiff;
      return b.value.goalsFor.compareTo(a.value.goalsFor);
    });
    return entries;
  }

  Map<String, dynamic> toFirestoreMap() => {
        'leagueType': leagueTypeCode,
        'leagueLevel': leagueLevel,
        'teams': teams,
        'teamStrengths': teamStrengths,
        'rounds': rounds.map((r) => r.toMap()).toList(),
        'standings': standings.map((name, standing) => MapEntry(name, standing.toMap())),
      };

  /// EN: Only [rounds]/[standings] ever change after a season is generated
  /// (LeagueSeasonService.completeMatchday updates just those two) — a
  /// dedicated copyWith keeps that update self-maintaining if a field is
  /// ever added to this model, instead of a call site having to remember
  /// to repeat every unrelated field by hand.
  /// TR: Bir sezon üretildikten sonra sadece [rounds]/[standings] değişir
  /// (LeagueSeasonService.completeMatchday sadece bu ikisini günceller) —
  /// özel bir copyWith, bu modele bir alan eklendiğinde bu güncellemeyi
  /// kendiliğinden güncel tutar, bir çağrı noktasının ilgisiz her alanı
  /// elle tekrarlamayı hatırlamasına gerek kalmadan.
  LeagueSeason copyWith({List<LeagueRound>? rounds, Map<String, TeamStanding>? standings}) {
    return LeagueSeason(
      leagueTypeCode: leagueTypeCode,
      leagueLevel: leagueLevel,
      teams: teams,
      teamStrengths: teamStrengths,
      rounds: rounds ?? this.rounds,
      standings: standings ?? this.standings,
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
