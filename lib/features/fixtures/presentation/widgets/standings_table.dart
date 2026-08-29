// EN: League standings table (Faz 11 user feedback — "puan durumu
//     eklememişsin... popüler sitelerin puan durumlarını incele"), columns
//     modeled after popular football sites: Sıra/Takım/O/G/B/M/A/Y/Av/P.
//     The player's own row is highlighted; the top 2 (promotion zone) get a
//     green left border, the bottom 2 (relegation zone) a red one — the
//     same top-2-up/bottom-2-down rule LeagueSeasonService applies at
//     season end.
// TR: Lig puan durumu tablosu (Faz 11 kullanıcı geri bildirimi — "puan
//     durumu eklememişsin... popüler sitelerin puan durumlarını incele"),
//     kolonlar popüler futbol sitelerinden esinlenilmiştir: Sıra/Takım/O/
//     G/B/M/A/Y/Av/P. Oyuncunun kendi satırı vurgulanır; ilk 2 (terfi
//     bölgesi) yeşil bir sol kenarlık, son 2 (küme düşme bölgesi) kırmızı
//     bir kenarlık alır — LeagueSeasonService'in sezon sonunda uyguladığı
//     aynı ilk-2-yukarı/son-2-aşağı kuralı.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../../club/domain/models/league_season.dart';
import '../../../club_identity/domain/models/club_crest.dart';
import '../../../club_identity/domain/rival_crest_generator.dart';
import '../../../club_identity/presentation/providers/club_identity_providers.dart';
import '../../../club_identity/presentation/widgets/club_crest_widget.dart';

class StandingsTable extends ConsumerWidget {
  const StandingsTable({super.key, required this.season, required this.clubName});

  final LeagueSeason season;
  final String clubName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ranked = season.sortedStandings;
    final ownCrest = ref.watch(currentClubIdentityProvider).value?.crest;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 16,
              headingRowColor: WidgetStateProperty.all(AppColors.surfaceElevated),
              headingTextStyle: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 0.3,
              ),
              dataTextStyle: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
              dividerThickness: 0.6,
              columns: [
                DataColumn(label: Text('standings.rank'.tr())),
                DataColumn(label: Text('standings.team'.tr())),
                DataColumn(label: Text('standings.played'.tr()), numeric: true),
                DataColumn(label: Text('standings.won'.tr()), numeric: true),
                DataColumn(label: Text('standings.drawn'.tr()), numeric: true),
                DataColumn(label: Text('standings.lost'.tr()), numeric: true),
                DataColumn(label: Text('standings.goals_for'.tr()), numeric: true),
                DataColumn(label: Text('standings.goals_against'.tr()), numeric: true),
                DataColumn(label: Text('standings.goal_difference'.tr()), numeric: true),
                DataColumn(label: Text('standings.points'.tr()), numeric: true),
              ],
              rows: [
                for (var i = 0; i < ranked.length; i++)
                  _buildRow(rank: i + 1, entry: ranked[i], total: ranked.length, ownCrest: ownCrest),
              ],
            ),
          ),
        ),
      ),
    );
  }

  DataRow _buildRow({
    required int rank,
    required MapEntry<String, TeamStanding> entry,
    required int total,
    required ClubCrest? ownCrest,
  }) {
    final isPlayer = entry.key == clubName;
    final isPromotionZone = rank <= leaguePromotionZoneSize;
    final isRelegationZone = rank > total - leagueRelegationZoneSize;

    final zoneColor = isPromotionZone
        ? AppColors.conditionHigh
        : (isRelegationZone ? AppColors.warning : Colors.transparent);

    final crest = isPlayer ? (ownCrest ?? crestForRivalName(entry.key)) : crestForRivalName(entry.key);

    return DataRow(
      color: isPlayer
          ? WidgetStateProperty.all(AppColors.accent.withValues(alpha: 0.16))
          : null,
      cells: [
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 4, height: 16, color: zoneColor),
              const SizedBox(width: 6),
              Text('$rank'), // localization-ok: numeric rank
            ],
          ),
        ),
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClubCrestWidget(crest: crest, size: 22),
              const SizedBox(width: 6),
              Text(
                entry.key,
                style: TextStyle(
                  fontWeight: isPlayer ? FontWeight.bold : null,
                  color: isPlayer ? AppColors.accent : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        DataCell(Text('${entry.value.played}')), // localization-ok: numeric stat
        DataCell(Text('${entry.value.won}')), // localization-ok: numeric stat
        DataCell(Text('${entry.value.drawn}')), // localization-ok: numeric stat
        DataCell(Text('${entry.value.lost}')), // localization-ok: numeric stat
        DataCell(Text('${entry.value.goalsFor}')), // localization-ok: numeric stat
        DataCell(Text('${entry.value.goalsAgainst}')), // localization-ok: numeric stat
        DataCell(Text('${entry.value.goalDifference}')), // localization-ok: numeric stat
        DataCell(Text(
          '${entry.value.points}', // localization-ok: numeric stat
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent),
        )),
      ],
    );
  }
}
