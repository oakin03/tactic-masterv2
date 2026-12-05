// EN: Offline match simulation engine — placeholder mathematics per the
//     project plan (section 17): the user defined *what* should influence a
//     match (squad strength, randomness), the developer designs the *exact*
//     formulas here, to be tuned after user playtesting. Runs entirely
//     client-side because offline match outcomes only affect the playing
//     user (see project plan's security architecture, section 5).
// TR: Offline maç simülasyon motoru — proje planına (bölüm 17) göre yer
//     tutucu matematik: kullanıcı bir maçı NELERİN etkilemesi gerektiğini
//     tanımladı (kadro gücü, rastgelelik), kesin formülleri burada the developer
//     tasarlıyor, kullanıcı playtest'i sonrası ince ayar yapılacak. Tamamen
//     client-side çalışır çünkü offline maç sonuçları sadece oynayan
//     kullanıcıyı etkiler (bkz. proje planının güvenlik mimarisi, bölüm 5).
import 'dart:math';

import '../../player/domain/models/player.dart';
import '../../player/domain/models/player_position.dart';
import '../../player/domain/player_attribute_generator.dart';
import '../../tactics/domain/models/mentality.dart';
import '../../tactics/domain/models/passing_style.dart';
import '../../tactics/domain/models/pressing_intensity.dart';
import '../../tactics/domain/models/team_aggression.dart';
import 'models/match_event.dart';
import 'models/match_result.dart';
import 'models/match_stats.dart';

const _opponentClubNames = [
  'Yildizspor', 'Kartal SK', 'Deniz Yildizi', 'Anadolu FK', 'Sahil Spor',
  'Baskent United', 'Kale Spor', 'Rüzgar FK', 'Toprak SK', 'Cimen Yildizlari',
];

const _opponentFirstNames = [
  'Furkan', 'Metin', 'Selim', 'Tarik', 'Volkan', 'Gokhan', 'Hakan', 'Ilker',
  'Serdar', 'Murat', 'Kadir', 'Cenk', 'Erhan', 'Fatih', 'Levent',
];

const _opponentLastNames = [
  'Aydogan', 'Cetin', 'Sarikaya', 'Ozkan', 'Tekin', 'Yalcin', 'Uzun',
  'Koc', 'Simsek', 'Aksoy', 'Bozkurt', 'Cinar', 'Duman', 'Ergin',
];

class MatchEngine {
  MatchEngine({Random? random}) : _random = random ?? Random();

  final Random _random;

  String generateOpponentName() {
    return _opponentClubNames[_random.nextInt(_opponentClubNames.length)];
  }

  /// EN: Generates a throwaway (never persisted) 11-player opponent squad
  /// with ratings scattered around [averageRating] — good enough for a
  /// placeholder single-match simulation.
  /// TR: [averageRating] etrafında dağılmış, bir kerelik (asla
  /// kaydedilmeyen) 11 oyunculu bir rakip kadro üretir — yer tutucu tekil
  /// maç simülasyonu için yeterli.
  List<Player> generateOpponentSquad(int averageRating) {
    const positions = [
      PlayerPosition.goalkeeper,
      PlayerPosition.leftBack,
      PlayerPosition.centerBack,
      PlayerPosition.centerBack,
      PlayerPosition.rightBack,
      PlayerPosition.defensiveMidfielder,
      PlayerPosition.centralMidfielder,
      PlayerPosition.centralMidfielder,
      PlayerPosition.leftWinger,
      PlayerPosition.striker,
      PlayerPosition.rightWinger,
    ];

    return [
      for (var i = 0; i < positions.length; i++)
        () {
          final rating = (averageRating + _random.nextInt(11) - 5).clamp(30, 99);
          return Player(
            id: 'opponent_$i',
            name: '${_opponentFirstNames[_random.nextInt(_opponentFirstNames.length)]} '
                '${_opponentLastNames[_random.nextInt(_opponentLastNames.length)]}',
            position: positions[i],
            overallRating: rating,
            age: 18 + _random.nextInt(16),
            stamina: 60 + _random.nextInt(26),
            potential: averageRating,
            level: 1,
            attributes: generateAttributes(position: positions[i], overallRating: rating, random: _random),
          );
        }(),
    ];
  }

  MatchResult simulate({
    required List<Player> homeStartingXI,
    required List<Player> awayStartingXI,
    required String opponentName,
    // EN: Faz 11 — a league fixture sometimes has the player's club as the
    //     visiting team, but every other screen (fixtures, club stats,
    //     league promotion) assumes `homeScore` is always the PLAYER's
    //     score and `awayScore` is always the opponent's — changing that
    //     convention would ripple through many already-working files. So
    //     [homeStartingXI]/[awayStartingXI] here always mean player/
    //     opponent, never literal match venue; this flag alone decides
    //     which side's strength gets the real-world home-advantage bonus,
    //     keeping the outcome realistic without touching that convention.
    // TR: Faz 11 — bir lig fikstüründe oyuncunun kulübü bazen deplasman
    //     takımı olur, ama diğer her ekran (fikstür, kulüp istatistikleri,
    //     lig terfisi) `homeScore`'un her zaman OYUNCUNUN skoru,
    //     `awayScore`'un her zaman rakibin skoru olduğunu varsayar — bu
    //     kuralı değiştirmek zaten çalışan birçok dosyaya yayılırdı. Bu
    //     yüzden buradaki [homeStartingXI]/[awayStartingXI] her zaman
    //     oyuncu/rakip anlamına gelir, asla gerçek maç venue'sü değil; bu
    //     bayrak tek başına hangi tarafın gücünün gerçek dünya ev sahibi
    //     avantajı bonusunu aldığına karar verir, bu kuralı bozmadan
    //     sonucu gerçekçi tutar.
    bool homeAdvantageForFirstTeam = true,
    // EN: Faz 17 — the player's own quick-tactic choices (see Lineup's
    //     header for why these 4 live there). The opponent side has no
    //     saved Lineup of its own (AI opponents are throwaway-generated
    //     squads, never a persisted tactic sheet), so it always plays at
    //     the neutral defaults below rather than pretending to have a real
    //     preference.
    // TR: Faz 17 — oyuncunun kendi hızlı-taktik seçimleri (bunların 4'ünün
    //     neden Lineup'ta yaşadığı için Lineup'ın başlığına bakın). Rakip
    //     tarafın kendine ait kaydedilmiş bir Lineup'ı yok (yapay zeka
    //     rakipler bir kerelik üretilen kadrolardır, asla kalıcı bir taktik
    //     sayfası değil), bu yüzden gerçek bir tercihi varmış gibi
    //     davranmak yerine her zaman aşağıdaki nötr varsayılanlarla oynar.
    TeamAggression homeAggression = TeamAggression.balanced,
    Mentality homeMentality = Mentality.balanced,
    PressingIntensity homePressing = PressingIntensity.medium,
    PassingStyle homePassingStyle = PassingStyle.medium,
    // EN: Faz 18 — the Pitch Quality (Saha Bakımı) facility's wired effect:
    //     extra home-advantage strength on top of the flat [homeAdvantage],
    //     only when [homeAdvantageForFirstTeam] is true (a better-kept pitch
    //     only helps when it's actually the player's own pitch).
    // TR: Faz 18 — Saha Bakımı (Pitch Quality) tesisinin bağlanmış etkisi:
    //     [homeAdvantageForFirstTeam] doğruyken (daha iyi bakılan bir saha
    //     sadece gerçekten oyuncunun kendi sahasıyken yardımcı olur), düz
    //     [homeAdvantage]'ın üzerine ekstra ev sahibi avantajı gücü.
    int pitchQualityBonus = 0,
  }) {
    const homeAdvantage = 3;
    final homeStrength = _averageRating(homeStartingXI) +
        (homeAdvantageForFirstTeam ? homeAdvantage + pitchQualityBonus : 0);
    final awayStrength =
        _averageRating(awayStartingXI) + (homeAdvantageForFirstTeam ? 0 : homeAdvantage);
    final strengthDiff = homeStrength - awayStrength;

    final expectedHomeGoals =
        ((1.3 + strengthDiff * 0.05) * _mentalityGoalMultiplier(homeMentality)).clamp(0.2, 5.0);
    final expectedAwayGoals =
        ((1.1 - strengthDiff * 0.05) * _mentalityConcedeMultiplier(homeMentality)).clamp(0.2, 5.0);

    final homeGoals = _samplePoisson(expectedHomeGoals);
    final awayGoals = _samplePoisson(expectedAwayGoals);

    final events = <MatchEvent>[
      ..._generateGoalEvents(homeGoals, MatchSide.home, homeStartingXI),
      ..._generateGoalEvents(awayGoals, MatchSide.away, awayStartingXI),
      ..._generateCardEvents(
        MatchSide.home,
        homeStartingXI,
        cardMultiplier: _cardMultiplier(homeAggression),
      ),
      ..._generateCardEvents(MatchSide.away, awayStartingXI),
    ]..sort((a, b) => a.minute.compareTo(b.minute));

    final possessionShift = _mentalityPossessionShift(homeMentality) +
        _pressingPossessionShift(homePressing) +
        _passingStylePossessionShift(homePassingStyle);

    final stats = _generateStats(
      strengthDiff: strengthDiff,
      homeGoals: homeGoals,
      awayGoals: awayGoals,
      events: events,
      possessionShift: possessionShift,
      homeFoulMultiplier: _foulMultiplier(homeAggression) * _pressingFoulMultiplier(homePressing),
    );

    return MatchResult(
      opponentName: opponentName,
      homeScore: homeGoals,
      awayScore: awayGoals,
      events: events,
      stats: stats,
      playedAt: DateTime.now(),
    );
  }

  /// EN: Faz 11 — a lighter-weight score-only simulation for the AI-vs-AI
  /// matches a league round's other 7 fixtures need (no player squads to
  /// draw scorers/cards from, so no events/stats — LeagueSeasonService only
  /// needs the final score to update the standings table). Reuses the same
  /// Poisson-goals approach as [simulate] for a consistent feel.
  /// TR: Faz 11 — bir lig turunun diğer 7 fikstürünün ihtiyaç duyduğu
  /// yapay zeka-yapay zeka maçları için daha hafif, sadece-skor bir
  /// simülasyon (golcü/kart çekilecek oyuncu kadrosu yok, bu yüzden olay/
  /// istatistik yok — LeagueSeasonService puan durumu tablosunu
  /// güncellemek için sadece final skora ihtiyaç duyar). Tutarlı bir his
  /// için [simulate] ile aynı Poisson-gol yaklaşımını yeniden kullanır.
  (int homeGoals, int awayGoals) simulateScoreOnly({
    required double homeStrength,
    required double awayStrength,
  }) {
    const homeAdvantage = 3;
    final strengthDiff = (homeStrength + homeAdvantage) - awayStrength;
    final expectedHomeGoals = (1.3 + strengthDiff * 0.05).clamp(0.2, 5.0);
    final expectedAwayGoals = (1.1 - strengthDiff * 0.05).clamp(0.2, 5.0);
    return (_samplePoisson(expectedHomeGoals), _samplePoisson(expectedAwayGoals));
  }

  double _averageRating(List<Player> players) {
    if (players.isEmpty) return 50;
    final total = players.fold<int>(0, (sum, p) => sum + p.overallRating);
    return total / players.length;
  }

  /// EN: Knuth's algorithm for sampling from a Poisson distribution — gives
  /// a more realistic goal-count spread than a flat random range.
  /// TR: Poisson dağılımından örnekleme için Knuth algoritması — düz bir
  /// rastgele aralıktan daha gerçekçi bir gol sayısı dağılımı verir.
  int _samplePoisson(double lambda) {
    final l = exp(-lambda);
    var k = 0;
    var p = 1.0;
    do {
      k++;
      p *= _random.nextDouble();
    } while (p > l);
    return k - 1;
  }

  List<MatchEvent> _generateGoalEvents(
    int count,
    MatchSide side,
    List<Player> squad,
  ) {
    final scorers = squad.where((p) => p.position != PlayerPosition.goalkeeper).toList();
    if (scorers.isEmpty) return [];

    return List.generate(count, (_) {
      final scorer = _pickWeightedByAttack(scorers);
      return MatchEvent(
        minute: 1 + _random.nextInt(90),
        type: MatchEventType.goal,
        side: side,
        playerName: scorer.name,
        playerId: scorer.id,
      );
    });
  }

  List<MatchEvent> _generateCardEvents(
    MatchSide side,
    List<Player> squad, {
    double cardMultiplier = 1.0,
  }) {
    if (squad.isEmpty) return [];
    final events = <MatchEvent>[];

    final yellowCount = _samplePoisson(1.6 * cardMultiplier);
    for (var i = 0; i < yellowCount; i++) {
      final player = squad[_random.nextInt(squad.length)];
      events.add(MatchEvent(
        minute: 1 + _random.nextInt(90),
        type: MatchEventType.yellowCard,
        side: side,
        playerName: player.name,
        playerId: player.id,
      ));
    }

    if (_random.nextDouble() < 0.08 * cardMultiplier) {
      final player = squad[_random.nextInt(squad.length)];
      events.add(MatchEvent(
        minute: 1 + _random.nextInt(90),
        type: MatchEventType.redCard,
        side: side,
        playerName: player.name,
        playerId: player.id,
      ));
    }

    return events;
  }

  /// EN: Faz 17 — [TeamAggression] ("Sertlik") placeholder multipliers for
  /// card frequency and fouls: harder tackling teams pick up (and commit)
  /// more of both. The developer's placeholder per the project plan, to be tuned
  /// after user playtesting like every other formula in this file.
  /// TR: Faz 17 — kart sıklığı ve faul için [TeamAggression] ("Sertlik") yer
  /// tutucu çarpanları: daha sert müdahale eden takımlar ikisinden de daha
  /// fazla alır (ve yapar). Bu dosyadaki diğer her formül gibi, proje
  /// planına göre geliştiricinin yer tutucusu, kullanıcı playtest'i sonrası ince
  /// ayar yapılacak.
  double _cardMultiplier(TeamAggression aggression) => switch (aggression) {
        TeamAggression.gentle => 0.6,
        TeamAggression.balanced => 1.0,
        TeamAggression.hard => 1.7,
      };

  double _foulMultiplier(TeamAggression aggression) => switch (aggression) {
        TeamAggression.gentle => 0.7,
        TeamAggression.balanced => 1.0,
        TeamAggression.hard => 1.4,
      };

  /// EN: Faz 17 — [PressingIntensity] ("Pres") placeholder: pressing high up
  /// the pitch draws more fouls (more physical duels), pressing low draws
  /// fewer.
  /// TR: Faz 17 — [PressingIntensity] ("Pres") yer tutucusu: sahanın
  /// yukarısında pres yapmak daha fazla faul çeker (daha fazla fiziksel
  /// mücadele), düşük pres daha azını çeker.
  double _pressingFoulMultiplier(PressingIntensity pressing) => switch (pressing) {
        PressingIntensity.low => 0.9,
        PressingIntensity.medium => 1.0,
        PressingIntensity.high => 1.25,
      };

  /// EN: Faz 17 — [Mentality] ("Mentalite") placeholder effect on expected
  /// goals: more attacking mentalities raise the team's own scoring rate
  /// but also how much it concedes (an open game cuts both ways); "Kaleye
  /// Otobüs Çek" suppresses both heavily.
  /// TR: Faz 17 — [Mentality] ("Mentalite")'nin beklenen gollere yer tutucu
  /// etkisi: daha hücumcu mentaliteler takımın kendi gol oranını yükseltir
  /// ama ne kadar gol yediğini de (açık bir maç iki tarafı da etkiler);
  /// "Kaleye Otobüs Çek" ikisini de ağır şekilde bastırır.
  double _mentalityGoalMultiplier(Mentality mentality) => switch (mentality) {
        Mentality.attacking => 1.15,
        Mentality.balanced => 1.0,
        Mentality.possession => 1.0,
        Mentality.counter => 1.05,
        Mentality.parkTheBus => 0.7,
      };

  double _mentalityConcedeMultiplier(Mentality mentality) => switch (mentality) {
        Mentality.attacking => 1.1,
        Mentality.balanced => 1.0,
        Mentality.possession => 0.95,
        Mentality.counter => 1.0,
        Mentality.parkTheBus => 0.75,
      };

  /// EN: Faz 17 — placeholder possession-percentage shifts (added to the
  /// existing [strengthDiff]-based formula) from [Mentality], [PressingIntensity]
  /// and [PassingStyle]: holding the ball more (Topa Sahip Ol / high press /
  /// short passing) raises possession, sitting deep or playing long lowers
  /// it. The final clamp to [30, 70] in [_generateStats] still applies, so
  /// these shifts nudge the number rather than letting any one setting
  /// dominate it.
  /// TR: Faz 17 — [Mentality], [PressingIntensity] ve [PassingStyle]'dan
  /// gelen, mevcut [strengthDiff] tabanlı formüle eklenen yer tutucu topa
  /// sahip olma yüzdesi kaymaları: topu daha çok elde tutmak (Topa Sahip Ol
  /// / yüksek pres / kısa pas) topa sahip olmayı yükseltir, geride durmak ya
  /// da uzun oynamak düşürür. [_generateStats]'taki [30, 70] son kırpması
  /// yine de uygulanır, bu yüzden bu kaymalar sayıyı iter, tek bir ayarın
  /// ona tamamen hakim olmasına izin vermez.
  int _mentalityPossessionShift(Mentality mentality) => switch (mentality) {
        Mentality.attacking => 3,
        Mentality.balanced => 0,
        Mentality.possession => 8,
        Mentality.counter => -8,
        Mentality.parkTheBus => -15,
      };

  int _pressingPossessionShift(PressingIntensity pressing) => switch (pressing) {
        PressingIntensity.low => -5,
        PressingIntensity.medium => 0,
        PressingIntensity.high => 5,
      };

  int _passingStylePossessionShift(PassingStyle style) => switch (style) {
        PassingStyle.short => 6,
        PassingStyle.medium => 0,
        PassingStyle.long => -6,
      };

  /// EN: Picks a random scorer, weighting forwards > midfielders > defenders
  /// so goals cluster (loosely) around attacking players — plus (Faz 18) a
  /// skill bonus from [Player.attributes.shotPower]/[heading], so a
  /// higher-finishing striker scores noticeably more than a low one at the
  /// same position, rather than every forward being an interchangeable
  /// number. This is the match engine's first real use of the Faz 18
  /// attribute system, per the project owner's explicit requirement ("Bu da
  /// maçın oynanışını etkilemeli").
  /// TR: Hücumcuları > orta sahaları > defansları ağırlıklandırarak rastgele
  /// bir golcü seçer, böylece goller (gevşek biçimde) hücum oyuncuları
  /// etrafında yoğunlaşır — artı (Faz 18) [Player.attributes.shotPower]/
  /// [heading]'den bir yetenek bonusu, böylece bitiriciliği daha yüksek bir
  /// forvet, her forvet birbirinin yerine geçebilir bir sayıymış gibi
  /// değil, aynı mevkideki düşük olandan belirgin şekilde daha çok gol
  /// atar. Bu, maç motorunun Faz 18 özellik sisteminin ilk gerçek kullanımı,
  /// proje sahibinin açık talebine göre ("Bu da maçın oynanışını
  /// etkilemeli").
  Player _pickWeightedByAttack(List<Player> players) {
    int weightFor(Player player) {
      final categoryWeight = switch (player.position.category) {
        PositionCategory.forward => 4,
        PositionCategory.midfielder => 2,
        PositionCategory.defender => 1,
        PositionCategory.goalkeeper => 0,
      };
      final skillBonus = ((player.attributes.shotPower + player.attributes.heading) / 40).round();
      return max(categoryWeight + skillBonus, 0);
    }

    final totalWeight = players.fold<int>(0, (sum, p) => sum + weightFor(p));
    var roll = _random.nextInt(max(totalWeight, 1));

    for (final player in players) {
      final weight = weightFor(player);
      if (roll < weight) return player;
      roll -= weight;
    }
    return players.last;
  }

  MatchStats _generateStats({
    required double strengthDiff,
    required int homeGoals,
    required int awayGoals,
    required List<MatchEvent> events,
    int possessionShift = 0,
    double homeFoulMultiplier = 1.0,
  }) {
    final homePossession = (50 + strengthDiff * 1.5 + possessionShift).clamp(30, 70).round();
    final awayPossession = 100 - homePossession;

    final homeShots = (8 + homePossession / 8 + _random.nextInt(6)).round();
    final awayShots = (8 + awayPossession / 8 + _random.nextInt(6)).round();

    final homeShotsOnTarget = (homeShots * (0.35 + _random.nextDouble() * 0.2))
        .round()
        .clamp(homeGoals, homeShots);
    final awayShotsOnTarget = (awayShots * (0.35 + _random.nextDouble() * 0.2))
        .round()
        .clamp(awayGoals, awayShots);

    double xgFor(int shotsOnTarget, int goals) =>
        (shotsOnTarget * 0.28 + goals * 0.4 + _random.nextDouble() * 0.5);

    int countEvents(MatchSide side, MatchEventType type) => events
        .where((e) => e.side == side && e.type == type)
        .length;

    TeamMatchStats buildTeamStats(
      MatchSide side,
      int possession,
      int shots,
      int shotsOnTarget,
      int goals,
      double foulMultiplier,
    ) {
      return TeamMatchStats(
        possession: possession,
        shots: shots,
        shotsOnTarget: shotsOnTarget,
        xg: double.parse(xgFor(shotsOnTarget, goals).toStringAsFixed(2)),
        fouls: ((6 + _random.nextInt(9)) * foulMultiplier).round(),
        yellowCards: countEvents(side, MatchEventType.yellowCard),
        redCards: countEvents(side, MatchEventType.redCard),
        offside: _random.nextInt(4),
        corners: 2 + _random.nextInt(7),
      );
    }

    return MatchStats(
      home: buildTeamStats(
        MatchSide.home,
        homePossession,
        homeShots,
        homeShotsOnTarget,
        homeGoals,
        homeFoulMultiplier,
      ),
      away: buildTeamStats(
        MatchSide.away,
        awayPossession,
        awayShots,
        awayShotsOnTarget,
        awayGoals,
        1.0,
      ),
    );
  }
}
