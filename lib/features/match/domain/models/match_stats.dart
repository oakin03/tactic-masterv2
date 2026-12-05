// EN: Per-team and combined match statistics (project doc section 4's
//     tracked stats: possession, shots, shots on target, xG, fouls, cards,
//     offside, corners — explicitly no saves/kurtarış). Placeholder numbers
//     are produced by MatchEngine for now; the exact formulas are the developer's
//     to refine after playtesting, per the project plan.
// TR: Takım bazlı ve birleşik maç istatistikleri (proje dokümanı bölüm
//     4'teki takip edilen istatistikler: top hakimiyeti, şut, isabetli şut,
//     xG, faul, kartlar, ofsayt, korner — açıkça kurtarış YOK). Şimdilik yer
//     tutucu sayılar MatchEngine tarafından üretiliyor; kesin formüller
//     proje planına göre playtest sonrası geliştiricinin iyileştireceği şey.
class TeamMatchStats {
  const TeamMatchStats({
    required this.possession,
    required this.shots,
    required this.shotsOnTarget,
    required this.xg,
    required this.fouls,
    required this.yellowCards,
    required this.redCards,
    required this.offside,
    required this.corners,
  });

  factory TeamMatchStats.fromMap(Map<String, dynamic> map) {
    return TeamMatchStats(
      possession: map['possession'] as int,
      shots: map['shots'] as int,
      shotsOnTarget: map['shotsOnTarget'] as int,
      xg: (map['xg'] as num).toDouble(),
      fouls: map['fouls'] as int,
      yellowCards: map['yellowCards'] as int,
      redCards: map['redCards'] as int,
      offside: map['offside'] as int,
      corners: map['corners'] as int,
    );
  }

  final int possession;
  final int shots;
  final int shotsOnTarget;
  final double xg;
  final int fouls;
  final int yellowCards;
  final int redCards;
  final int offside;
  final int corners;

  Map<String, dynamic> toMap() => {
        'possession': possession,
        'shots': shots,
        'shotsOnTarget': shotsOnTarget,
        'xg': xg,
        'fouls': fouls,
        'yellowCards': yellowCards,
        'redCards': redCards,
        'offside': offside,
        'corners': corners,
      };
}

class MatchStats {
  const MatchStats({required this.home, required this.away});

  factory MatchStats.fromMap(Map<String, dynamic> map) {
    return MatchStats(
      home: TeamMatchStats.fromMap(map['home'] as Map<String, dynamic>),
      away: TeamMatchStats.fromMap(map['away'] as Map<String, dynamic>),
    );
  }

  final TeamMatchStats home;
  final TeamMatchStats away;

  Map<String, dynamic> toMap() => {'home': home.toMap(), 'away': away.toMap()};
}
