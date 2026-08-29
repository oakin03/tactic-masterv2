// EN: Fixtures screen (project doc section 5, rebuilt Faz 11): two tabs —
//     Fikstür (the club's full 30-round schedule for the current
//     LeagueSeason, played and upcoming) and Puan Durumu (the 16-team
//     standings table). Tapping a played fixture fetches its detailed
//     MatchResult (by the id LeagueSeasonService stored on that
//     LeaguePairing) and opens the existing detail screen (Genel Bakış/
//     İstatistik).
// TR: Fikstür ekranı (proje dokümanı bölüm 5, Faz 11'de yeniden inşa
//     edildi): iki sekme — Fikstür (kulübün mevcut LeagueSeason'ı için tam
//     30 turluk fikstürü, oynanmış ve gelecek) ve Puan Durumu (16 takımlık
//     puan durumu tablosu). Oynanmış bir fikstüre dokunmak, detaylı
//     MatchResult'ını (LeagueSeasonService'in o LeaguePairing'e kaydettiği
//     id ile) getirir ve mevcut detay ekranını (Genel Bakış/İstatistik)
//     açar.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../club/domain/models/league_season.dart';
import '../../../club/presentation/providers/club_providers.dart';
import '../../../club/presentation/providers/league_season_providers.dart';
import '../../../match/presentation/providers/match_providers.dart';
import '../widgets/schedule_list.dart';
import '../widgets/standings_table.dart';

class FixturesScreen extends ConsumerWidget {
  const FixturesScreen({super.key});

  Future<void> _openFixtureDetail(
    BuildContext context,
    WidgetRef ref,
    String clubId,
    String leagueTypeCode,
    int leagueLevel,
    LeaguePairing fixture,
  ) async {
    final match = await ref.read(matchHistoryRepositoryProvider).getMatch(
          clubId: clubId,
          leagueTypeCode: leagueTypeCode,
          leagueLevel: leagueLevel,
          matchId: fixture.matchId!,
        );
    if (match == null || !context.mounted) return;
    context.push('/home/fixtures/detail', extra: match);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubAsync = ref.watch(currentClubProvider);
    final seasonAsync = ref.watch(currentLeagueSeasonProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('fixtures.title'.tr()),
          bottom: TabBar(
            tabs: [
              Tab(text: 'fixtures.schedule_tab'.tr()),
              Tab(text: 'fixtures.standings_tab'.tr()),
            ],
          ),
        ),
        body: clubAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
          data: (club) => seasonAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
            data: (season) {
              if (club == null || season == null) {
                return Center(child: Text('fixtures.no_matches_yet'.tr()));
              }

              return TabBarView(
                children: [
                  ScheduleList(
                    season: season,
                    clubName: club.name,
                    onTapPlayedFixture: (round, fixture) => _openFixtureDetail(
                      context,
                      ref,
                      club.id,
                      club.leagueType.code,
                      club.leagueLevel,
                      fixture,
                    ),
                  ),
                  StandingsTable(season: season, clubName: club.name),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
