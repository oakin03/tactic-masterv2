// EN: Pre-match screen (project doc section 2.1/2.5): shows the confirmed
//     lineup against the next scheduled opponent from the club's current
//     LeagueSeason (Faz 11 — replaced the old "roll a fresh random
//     opponent every visit" behavior; opponents, venue and round number now
//     come from a real fixed 30-round schedule, see
//     league_season_service.dart), with "Maça Başla" (play it out live) and
//     "Atla" (skip straight to the result, project doc section 2.5)
//     actions. If the club has no season yet (brand new, or reached Faz 11
//     for the first time), one is generated on the fly. If the club has
//     never saved a lineup yet (tactics/current doesn't exist —
//     currentLineupProvider's `data` case fires with `null`, a real,
//     permanent state, not a transient loading one), this falls back to
//     the same `Lineup.initial` default TacticsScreen seeds a fresh visit
//     with, so a brand-new club can play its first match without being
//     forced through the Taktik screen first.
// TR: Maç öncesi ekranı (proje dokümanı bölüm 2.1/2.5): onaylanmış dizilişi
//     kulübün mevcut LeagueSeason'ından bir sonraki planlanmış rakibe karşı
//     gösterir (Faz 11 — eski "her ziyarette taze rastgele bir rakip
//     yuvarla" davranışının yerini aldı; rakipler, venue ve tur numarası
//     artık gerçek, sabit 30 turluk bir fikstürden geliyor, bkz.
//     league_season_service.dart), "Maça Başla" (canlı oyna) ve "Atla"
//     (doğrudan sonuca geç, proje dokümanı bölüm 2.5) aksiyonlarıyla.
//     Kulübün henüz bir sezonu yoksa (yepyeni, ya da Faz 11'e ilk kez
//     ulaştı), anında bir tane üretilir. Kulüp henüz hiç diziliş
//     kaydetmediyse (tactics/current yok — currentLineupProvider'ın `data`
//     durumu `null` ile tetiklenir, ki bu geçici bir yükleme durumu değil,
//     gerçek ve kalıcı bir durumdur), bu, TacticsScreen'in taze bir
//     ziyareti tohumladığı aynı `Lineup.initial` varsayılanına düşer,
//     böylece yepyeni bir kulüp önce Taktik ekranından geçmeye
//     zorlanmadan ilk maçını oynayabilir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/features/club/domain/models/club.dart';
import 'package:tactic_master/features/club/presentation/providers/club_providers.dart';
import 'package:tactic_master/features/club/presentation/providers/league_season_providers.dart';
import 'package:tactic_master/features/match/domain/match_engine.dart';
import 'package:tactic_master/features/match/domain/models/match_setup.dart';
import 'package:tactic_master/features/match/presentation/providers/match_providers.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/presentation/providers/squad_providers.dart';
import 'package:tactic_master/features/tactics/domain/models/formation.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';
import 'package:tactic_master/features/tactics/presentation/providers/tactics_providers.dart';
import 'package:tactic_master/features/training/domain/models/club_training.dart';
import 'package:tactic_master/features/training/presentation/providers/training_providers.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../widgets/dual_team_pitch_view.dart';

class PreMatchScreen extends ConsumerStatefulWidget {
  const PreMatchScreen({super.key});

  @override
  ConsumerState<PreMatchScreen> createState() => _PreMatchScreenState();
}

class _PreMatchScreenState extends ConsumerState<PreMatchScreen> {
  final _engine = MatchEngine();
  String? _opponentSquadForName;
  List<Player>? _opponentSquad;
  bool _ensuringSeason = false;

  List<Player> _opponentSquadFor(String opponentName, int opponentStrength) {
    if (_opponentSquadForName != opponentName) {
      _opponentSquadForName = opponentName;
      _opponentSquad = _engine.generateOpponentSquad(opponentStrength);
    }
    return _opponentSquad!;
  }

  Future<void> _ensureSeason(Club club) async {
    if (_ensuringSeason) return;
    _ensuringSeason = true;
    // EN/TR: No setState needed — currentLeagueSeasonProvider's Firestore
    // stream picks up the newly-written season automatically.
    await ref.read(leagueSeasonServiceProvider).ensureSeasonExists(
          clubId: club.id,
          clubName: club.name,
          leagueType: club.leagueType,
          leagueLevel: club.leagueLevel,
        );
  }

  @override
  Widget build(BuildContext context) {
    final clubAsync = ref.watch(currentClubProvider);
    final squadAsync = ref.watch(currentSquadProvider);
    final lineupAsync = ref.watch(currentLineupProvider);
    final seasonAsync = ref.watch(currentLeagueSeasonProvider);
    final training = ref.watch(currentTrainingProvider).value ?? const ClubTraining.initial();

    return Scaffold(
      appBar: AppBar(title: Text('match.pre_match.title'.tr())),
      body: clubAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
        data: (club) => squadAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
          data: (squad) => lineupAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
            data: (savedLineup) => seasonAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
              data: (season) {
                if (club == null) {
                  return Center(child: Text('common.loading'.tr()));
                }
                if (season == null) {
                  _ensureSeason(club);
                  return const Center(child: CircularProgressIndicator());
                }
                final fixture = season.nextPlayerFixture;
                if (fixture == null) {
                  // EN/TR: Every round already played — LeagueSeasonService
                  // settles a finished season (and writes a fresh one)
                  // right when the last matchday completes, so this is a
                  // brief transitional state, not a dead end.
                  return const Center(child: CircularProgressIndicator());
                }
                final (round, pairing) = fixture;
                final isPlayerHomeVenue = pairing.home == club.name;
                final opponentName = isPlayerHomeVenue ? pairing.away : pairing.home;
                final opponentStrength = season.teamStrengths[opponentName] ?? 60;

                final lineup = savedLineup ?? Lineup.initial(kFormations.first, squad);
                final playersById = {for (final p in squad) p.id: p};
                // EN: Faz 18 — "antrenmana koyulan oyuncu maçta
                //     oynayamayacak": a player currently occupying a
                //     training slot is silently dropped from the XI here
                //     rather than shown as an error — the tactics screen's
                //     saved Lineup is left untouched, so they simply return
                //     once training finishes.
                // TR: Faz 18 — "antrenmana koyulan oyuncu maçta
                //     oynayamayacak": şu anda bir antrenman kutucuğunu
                //     dolduran bir oyuncu burada bir hata olarak
                //     gösterilmek yerine sessizce ilk 11'den çıkarılır —
                //     taktik ekranının kaydedilmiş Lineup'ı dokunulmadan
                //     kalır, böylece antrenman bitince basitçe geri döner.
                final homeStartingXI = lineup.slotAssignments.values
                    .map((playerId) => playersById[playerId])
                    .whereType<Player>()
                    .where((player) => !training.trainingPlayerIds.contains(player.id))
                    .toList();

                final opponentSquad = _opponentSquadFor(opponentName, opponentStrength);

                final setup = MatchSetup(
                  clubId: club.id,
                  clubName: club.name,
                  leagueType: club.leagueType,
                  leagueLevel: club.leagueLevel,
                  homeStartingXI: homeStartingXI,
                  awayStartingXI: opponentSquad,
                  opponentName: opponentName,
                  round: round,
                  lineup: lineup,
                  squad: squad,
                  isPlayerHomeVenue: isPlayerHomeVenue,
                );

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'match.pre_match.round'.tr(namedArgs: {'round': '$round'}),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    club.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                Text(
                                  'match.pre_match.versus'.tr(),
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent),
                                ),
                                Expanded(
                                  child: Text(
                                    setup.opponentName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isPlayerHomeVenue
                                  ? 'match.pre_match.home_venue'.tr()
                                  : 'match.pre_match.away_venue'.tr(),
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 12),
                            Divider(color: AppColors.border, height: 1),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'tactics.formation'.tr(),
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                                Text(
                                  lineup.formation.displayName,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'match.pre_match.your_lineup'.tr(),
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                                Text(
                                  '${homeStartingXI.length}/11', // localization-ok: numeric count
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      DualTeamPitchView(
                        homeLineup: lineup,
                        homePlayersById: playersById,
                        awayStartingXI: opponentSquad,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => context.push('/home/match/live', extra: setup),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: Text('match.start'.tr()),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => context.push(
                            '/home/match/live',
                            extra: setup.copyWith(skipAnimation: true),
                          ),
                          child: Text('match.skip'.tr()),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
