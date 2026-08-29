// EN: Live match screen (project doc section 3): a 3-tab shell (Saha/
//     Kondisyon/İstatistik) over the match simulated once at screen entry.
//     Ticks a simulated minute counter from 0 to 90 (or jumps straight
//     there if MatchSetup.skipAnimation is set, project doc section 2.5's
//     Skip), driving the Kondisyon tab's fatigue values and the İstatistik
//     tab's progressively-revealed stats (Phase 5), then persists the
//     result and shows "Maçtan Çık" (project doc section 2.5). Faz 12 added:
//     a 1x/2x/3x speed control that restarts the tick Timer at a different
//     interval, a "Taktik" action opening the mid-match tactics bottom sheet
//     (UI-only, see mid_match_tactics_sheet.dart's header for why), and
//     career-stat increments for the player's own squad once the match ends.
// TR: Canlı maç ekranı (proje dokümanı bölüm 3): ekrana girişte bir kez
//     simüle edilen maç üzerinde 3 sekmeli bir kabuk (Saha/Kondisyon/
//     İstatistik). Simüle edilen dakika sayacını 0'dan 90'a kadar ilerletir
//     (ya da MatchSetup.skipAnimation ayarlıysa doğrudan sona atlar, proje
//     dokümanı bölüm 2.5'in Atla'sı); bu sayaç Kondisyon sekmesinin
//     yorgunluk değerlerini ve İstatistik sekmesinin kademeli açığa çıkan
//     istatistiklerini besler (Faz 5), ardından sonucu kalıcı hale getirir
//     ve "Maçtan Çık" gösterir (proje dokümanı bölüm 2.5). Faz 12 eklediği:
//     tik Timer'ını farklı bir aralıkla yeniden başlatan bir 1x/2x/3x hız
//     kontrolü, maç içi taktik alt sayfasını açan bir "Taktik" aksiyonu
//     (sadece UI, nedeni için mid_match_tactics_sheet.dart'ın başlık
//     yorumuna bakın) ve maç bittiğinde oyuncunun kendi kadrosu için
//     kariyer istatistiği artışları.
import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/features/achievements/presentation/providers/achievements_providers.dart';
import 'package:tactic_master/features/club/presentation/providers/club_stats_providers.dart';
import 'package:tactic_master/features/facility/domain/models/club_facilities.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';
import 'package:tactic_master/features/facility/presentation/providers/facility_providers.dart';
import 'package:tactic_master/features/match/data/league_season_service.dart';
import 'package:tactic_master/features/match/domain/live_stats_calculator.dart';
import 'package:tactic_master/features/match/domain/match_engine.dart';
import 'package:tactic_master/features/match/domain/models/match_event.dart';
import 'package:tactic_master/features/match/domain/models/match_result.dart';
import 'package:tactic_master/features/match/domain/models/match_setup.dart';
import 'package:tactic_master/features/match/live_match/condition_tab/presentation/widgets/condition_tab_view.dart';
import 'package:tactic_master/features/match/live_match/pitch_tab/presentation/widgets/live_pitch_view.dart';
import 'package:tactic_master/features/match/live_match/presentation/widgets/mid_match_tactics_sheet.dart';
import 'package:tactic_master/features/match/live_match/stats_tab/presentation/widgets/stats_tab_view.dart';
import 'package:tactic_master/features/match/presentation/providers/match_providers.dart';
import 'package:tactic_master/features/player/presentation/providers/squad_providers.dart';
import 'package:tactic_master/features/season_pass/domain/season_pass_catalog.dart';
import 'package:tactic_master/features/season_pass/presentation/providers/season_pass_providers.dart';
import 'package:tactic_master/features/shop/presentation/providers/shop_providers.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';

/// EN: Faz 12 — 1x/2x/3x speed options; 2x is the project's original fixed
/// 180ms tick (project doc: "mevcut sabit hız ideal, bu 2x olsun").
/// TR: Faz 12 — 1x/2x/3x hız seçenekleri; 2x, projenin orijinal sabit
/// 180ms tik'i (proje dokümanı: "mevcut sabit hız ideal, bu 2x olsun").
const _tickIntervalsByspeed = {
  1: Duration(milliseconds: 360),
  2: Duration(milliseconds: 180),
  3: Duration(milliseconds: 90),
};

class LiveMatchScreen extends ConsumerStatefulWidget {
  const LiveMatchScreen({super.key, required this.setup});

  final MatchSetup setup;

  @override
  ConsumerState<LiveMatchScreen> createState() => _LiveMatchScreenState();
}

class _LiveMatchScreenState extends ConsumerState<LiveMatchScreen> {
  late final MatchResult _result;
  late final double _strengthDiff;
  late final int _momentumSeed;
  Timer? _timer;
  int _currentMinute = 0;
  bool _isFinished = false;
  bool _hasSaved = false;
  int _speed = 2;

  /// EN: Faz 12 — the mid-match tactics sheet's edits (UI-only, see
  /// mid_match_tactics_sheet.dart's header). Starts as the confirmed Lineup
  /// the match was set up with.
  /// TR: Faz 12 — maç içi taktik alt sayfasının değişiklikleri (sadece UI,
  /// bkz. mid_match_tactics_sheet.dart'ın başlığı). Maçın kurulduğu
  /// onaylanmış Lineup ile başlar.
  late Lineup _liveLineup;

  @override
  void initState() {
    super.initState();
    _liveLineup = widget.setup.lineup;
    final facilities =
        ref.read(currentFacilitiesProvider).value ?? const ClubFacilities.initial();
    _result = MatchEngine().simulate(
      homeStartingXI: widget.setup.homeStartingXI,
      awayStartingXI: widget.setup.awayStartingXI,
      opponentName: widget.setup.opponentName,
      homeAdvantageForFirstTeam: widget.setup.isPlayerHomeVenue,
      homeAggression: widget.setup.lineup.aggression,
      homeMentality: widget.setup.lineup.mentality,
      homePressing: widget.setup.lineup.pressing,
      homePassingStyle: widget.setup.lineup.passingStyle,
      pitchQualityBonus: facilities.levelOf(FacilityType.pitchQuality) - 1,
    );
    _strengthDiff = _averageRating(widget.setup.homeStartingXI) -
        _averageRating(widget.setup.awayStartingXI);
    _momentumSeed =
        Object.hash(widget.setup.clubId, widget.setup.round, widget.setup.opponentName);

    if (widget.setup.skipAnimation) {
      _currentMinute = 90;
      _isFinished = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _saveResult());
    } else {
      _timer = Timer.periodic(_tickIntervalsByspeed[_speed]!, _onTick);
    }
  }

  double _averageRating(List<dynamic> players) {
    if (players.isEmpty) return 50;
    final total = players.fold<int>(0, (sum, p) => sum + (p.overallRating as int));
    return total / players.length;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _onTick(Timer timer) {
    setState(() => _currentMinute++);
    if (_currentMinute >= 90) {
      timer.cancel();
      setState(() => _isFinished = true);
      _saveResult();
    }
  }

  void _skipToFullTime() {
    _timer?.cancel();
    setState(() {
      _currentMinute = 90;
      _isFinished = true;
    });
    _saveResult();
  }

  void _changeSpeed(int speed) {
    if (speed == _speed || _isFinished) return;
    setState(() => _speed = speed);
    _timer?.cancel();
    _timer = Timer.periodic(_tickIntervalsByspeed[_speed]!, _onTick);
  }

  Future<void> _openMidMatchTactics() async {
    final result = await showMidMatchTacticsSheet(
      context,
      lineup: _liveLineup,
      squad: widget.setup.squad,
    );
    if (result != null && mounted) {
      setState(() => _liveLineup = result);
    }
  }

  Future<void> _saveResult() async {
    if (_hasSaved) return;
    _hasSaved = true;
    final matchId = await ref.read(matchHistoryRepositoryProvider).saveOfflineMatch(
          clubId: widget.setup.clubId,
          leagueTypeCode: widget.setup.leagueType.code,
          leagueLevel: widget.setup.leagueLevel,
          result: _result,
        );

    // EN: Update the club's running offline totals (project doc section
    //     7.1) — a separate persistent counter from offlineLeagueHistory so
    //     it survives the history wipe on promotion.
    // TR: Kulübün çalışan offline toplamlarını güncelle (proje dokümanı
    //     bölüm 7.1) — terfideki geçmiş silme işleminden etkilenmemesi için
    //     offlineLeagueHistory'den ayrı, kalıcı bir sayaç.
    final won = _result.homeScore > _result.awayScore;
    final drew = _result.homeScore == _result.awayScore;

    // EN: Faz 19 — inputs for AchievementsRepository.recordMatchResult (see
    //     that method's header for why it never parses MatchResult itself):
    //     a clean sheet is the home side conceding nothing, and a
    //     "disciplined" match is the home side picking up no yellow/red card
    //     at all.
    // TR: Faz 19 — AchievementsRepository.recordMatchResult'ın girdileri
    //     (bu metodun neden MatchResult'ı hiç kendisi ayrıştırmadığı için
    //     başlığına bakın): gol yemeden bitirme, ev sahibi tarafın hiç gol
    //     yememesidir, ve "disiplinli" bir maç, ev sahibi tarafın hiç sarı/
    //     kırmızı kart görmemesidir.
    final cleanSheet = _result.awayScore == 0;
    final disciplined = !_result.events.any(
      (event) =>
          event.side == MatchSide.home &&
          (event.type == MatchEventType.yellowCard || event.type == MatchEventType.redCard),
    );

    // EN: Faz 12 — career stat increments for the player's own squad only
    //     (see SquadRepository.recordCareerStatsForMatch's header for why
    //     the opponent side is never included: its 'opponent_N' ids have no
    //     matching Firestore document).
    // TR: Faz 12 — sadece oyuncunun kendi kadrosu için kariyer istatistiği
    //     artışları (rakip tarafın neden hiç dahil edilmediği için bkz.
    //     SquadRepository.recordCareerStatsForMatch'in başlığı: 'opponent_N'
    //     id'lerinin karşılık gelen bir Firestore dokümanı yok).
    final goalsByPlayerId = <String, int>{};
    final yellowCardsByPlayerId = <String, int>{};
    final redCardsByPlayerId = <String, int>{};
    for (final event in _result.events) {
      if (event.side != MatchSide.home || event.playerId == null) continue;
      final target = switch (event.type) {
        MatchEventType.goal => goalsByPlayerId,
        MatchEventType.yellowCard => yellowCardsByPlayerId,
        MatchEventType.redCard => redCardsByPlayerId,
      };
      target[event.playerId!] = (target[event.playerId!] ?? 0) + 1;
    }

    // EN: The six writes below (offline totals, softCurrency reward,
    //     season pass XP, career stats, achievement progress, and
    //     season-day settlement) each touch a different document and none
    //     depends on another's result — only on [matchId] and [_result],
    //     both already known — so they run concurrently rather than as six
    //     sequential round trips at this player-visible "match just ended"
    //     moment. See each provider's own repository for why its write is a
    //     safe direct client write (ShopRepository's header comment covers
    //     the shared reasoning: no Blaze/Cloud Functions in this project,
    //     and no online opponent for any of these offline-match writes to be
    //     unfair to).
    // TR: Aşağıdaki altı yazma (offline toplamlar, softCurrency ödülü, pass
    //     sistemi XP'si, kariyer istatistikleri, başarı ilerlemesi ve maçday
    //     sonuçlandırması) her biri farklı bir dokümana dokunuyor ve
    //     hiçbiri diğerinin sonucuna bağlı değil — sadece zaten bilinen
    //     [matchId] ve [_result]'a bağlı — bu yüzden oyuncunun gördüğü bu
    //     "maç az önce bitti" anında altı sıralı gidiş-dönüş yerine
    //     eşzamanlı çalışırlar. Her yazmanın neden güvenli bir doğrudan
    //     client yazması olduğu için ilgili provider'ın kendi
    //     repository'sine bakın (ShopRepository'nin başlık yorumu paylaşılan
    //     gerekçeyi kapsar: bu projede Blaze/Cloud Functions yok, ve bu
    //     offline maç yazmalarından hiçbirine haksızlık edilecek bir online
    //     rakip yok).
    final seasonEndFuture = ref.read(leagueSeasonServiceProvider).completeMatchday(
          clubId: widget.setup.clubId,
          clubName: widget.setup.clubName,
          leagueType: widget.setup.leagueType,
          leagueLevel: widget.setup.leagueLevel,
          round: widget.setup.round,
          playerScore: _result.homeScore,
          opponentScore: _result.awayScore,
          matchId: matchId,
        );
    // EN: Faz 18 — Stadium's revenue bonus and Fan Zone's season-pass-xp
    //     bonus, both real facility effects (see facility_type.dart's
    //     header).
    // TR: Faz 18 — Stadyum'un gelir bonusu ve Taraftar Alanı'nın pass
    //     sistemi xp bonusu, ikisi de gerçek tesis etkileri (bkz.
    //     facility_type.dart'ın başlığı).
    final facilities =
        ref.read(currentFacilitiesProvider).value ?? const ClubFacilities.initial();
    final baseXpReward = won ? seasonPassXpWin : (drew ? seasonPassXpDraw : seasonPassXpLoss);
    final fanZoneLevel = facilities.levelOf(FacilityType.fanZone);
    final xpReward = (baseXpReward * (1 + (fanZoneLevel - 1) * 0.1)).round();
    await Future.wait([
      ref.read(clubStatsRepositoryProvider).recordOfflineMatchResult(
            widget.setup.clubId,
            won: won,
            drew: drew,
            goalsFor: _result.homeScore,
            goalsAgainst: _result.awayScore,
          ),
      ref.read(shopRepositoryProvider).earnSoftCurrencyForMatch(
            widget.setup.clubId,
            won: won,
            drew: drew,
            stadiumLevel: facilities.levelOf(FacilityType.stadium),
          ),
      ref.read(seasonPassRepositoryProvider).addXp(widget.setup.clubId, xpReward),
      ref.read(squadRepositoryProvider).recordCareerStatsForMatch(
            widget.setup.clubId,
            appearedPlayerIds: widget.setup.homeStartingXI.map((p) => p.id).toList(),
            goalsByPlayerId: goalsByPlayerId,
            yellowCardsByPlayerId: yellowCardsByPlayerId,
            redCardsByPlayerId: redCardsByPlayerId,
            won: won,
          ),
      ref.read(achievementsRepositoryProvider).recordMatchResult(
            widget.setup.clubId,
            goalsScored: _result.homeScore,
            won: won,
            cleanSheet: cleanSheet,
            disciplined: disciplined,
          ),
    ]);
    final seasonEnd = await seasonEndFuture;

    if (seasonEnd != null && mounted) {
      final messageKey = switch (seasonEnd.outcome) {
        SeasonOutcome.promoted => 'match.promoted',
        SeasonOutcome.relegated => 'match.relegated',
        SeasonOutcome.stayed => 'match.season_ended',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            messageKey.tr(namedArgs: {
              'league': 'leagues.${seasonEnd.newType.code}'.tr(),
              'level': '${seasonEnd.newLevel}',
            }),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final revealedEvents =
        _result.events.where((e) => e.minute <= _currentMinute).toList();
    final homeScore = revealedEvents
        .where((e) => e.type == MatchEventType.goal && e.side == MatchSide.home)
        .length;
    final awayScore = revealedEvents
        .where((e) => e.type == MatchEventType.goal && e.side == MatchSide.away)
        .length;

    return PopScope(
      canPop: _isFinished,
      child: DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: Text('${widget.setup.clubName} - ${widget.setup.opponentName}'), // localization-ok: club names
            automaticallyImplyLeading: _isFinished,
            actions: [
              if (!_isFinished) ...[
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1x')), // localization-ok: speed multiplier
                    ButtonSegment(value: 2, label: Text('2x')), // localization-ok: speed multiplier
                    ButtonSegment(value: 3, label: Text('3x')), // localization-ok: speed multiplier
                  ],
                  selected: {_speed},
                  onSelectionChanged: (selection) => _changeSpeed(selection.first),
                  showSelectedIcon: false,
                ),
                IconButton(
                  onPressed: _openMidMatchTactics,
                  icon: const Icon(Icons.tune),
                  tooltip: 'tactics.settings_button'.tr(),
                ),
                TextButton(
                  onPressed: _skipToFullTime,
                  child: Text('match.skip'.tr()),
                ),
              ],
            ],
            bottom: TabBar(
              tabs: [
                Tab(text: 'match.tabs.pitch'.tr()),
                Tab(text: 'match.tabs.condition'.tr()),
                Tab(text: 'match.tabs.stats'.tr()),
              ],
            ),
          ),
          body: TabBarView(
            children: [
              LivePitchView(
                homeName: widget.setup.clubName,
                awayName: widget.setup.opponentName,
                homeScore: homeScore,
                awayScore: awayScore,
                currentMinute: _currentMinute,
                isFinished: _isFinished,
                events: revealedEvents,
                homeLineup: _liveLineup,
                homePlayersById: {for (final p in widget.setup.squad) p.id: p},
                strengthDiff: _strengthDiff,
                momentumSeed: _momentumSeed,
              ),
              ConditionTabView(
                homeSquad: widget.setup.homeStartingXI,
                awaySquad: widget.setup.awayStartingXI,
                currentMinute: _currentMinute,
              ),
              StatsTabView(stats: liveStatsAt(_result, _currentMinute)),
            ],
          ),
          bottomNavigationBar: _isFinished
              ? SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => context.go('/home'),
                        child: Text('match.leave'.tr()),
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
