// EN: The full 30-round schedule for the player's club within their
//     current LeagueSeason (Faz 11 — replaces the old played-matches-only
//     list; unplayed rounds show too, per user feedback "eski fikstürler
//     artık kullanılamaz olacak / tüm fikstür gözükecek"). Only played rows
//     with a [LeaguePairing.matchId] are tappable (opens the detail
//     screen) — AI-vs-AI results never happen for the player's own row, so
//     this is never null for a played player fixture.
// TR: Oyuncunun kulübünün mevcut LeagueSeason'ı içindeki tam 30 turluk
//     fikstürü (Faz 11 — eski sadece-oynanmış-maçlar listesinin yerini
//     alır; oynanmamış turlar da gösterilir, kullanıcı geri bildirimine
//     göre "eski fikstürler artık kullanılamaz olacak / tüm fikstür
//     gözükecek"). Sadece bir [LeaguePairing.matchId]'si olan oynanmış
//     satırlar dokunulabilir (detay ekranını açar) — yapay zeka-yapay
//     zeka sonuçları oyuncunun kendi satırında asla olmaz, bu yüzden
//     oynanmış bir oyuncu fikstürü için bu asla null değildir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../../club/domain/models/league_season.dart';
import '../../../club_identity/domain/rival_crest_generator.dart';
import '../../../club_identity/presentation/widgets/club_crest_widget.dart';

class ScheduleList extends StatelessWidget {
  const ScheduleList({
    super.key,
    required this.season,
    required this.clubName,
    required this.onTapPlayedFixture,
  });

  final LeagueSeason season;
  final String clubName;
  final void Function(int round, LeaguePairing fixture) onTapPlayedFixture;

  @override
  Widget build(BuildContext context) {
    final rows = <(int round, LeaguePairing fixture)>[
      for (final leagueRound in season.rounds)
        if (leagueRound.fixtures.where((f) => f.involves(clubName)).firstOrNull != null)
          (leagueRound.round, leagueRound.fixtures.firstWhere((f) => f.involves(clubName))),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final (round, fixture) = rows[index];
        final isHome = fixture.home == clubName;
        final opponentName = isHome ? fixture.away : fixture.home;
        final playerScore = isHome ? fixture.homeScore : fixture.awayScore;
        final opponentScore = isHome ? fixture.awayScore : fixture.homeScore;
        final played = fixture.isPlayed;

        Widget? leading;
        if (played) {
          final won = playerScore! > opponentScore!;
          final drew = playerScore == opponentScore;
          leading = CircleAvatar(
            backgroundColor: won ? AppColors.conditionHigh : (drew ? AppColors.textSecondary : AppColors.warning),
            foregroundColor: AppColors.background,
            child: Text(
              won
                  ? 'fixtures.win_badge'.tr()
                  : (drew ? 'fixtures.draw_badge'.tr() : 'fixtures.loss_badge'.tr()),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          );
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: leading,
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClubCrestWidget(crest: crestForRivalName(opponentName), size: 24),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    opponentName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            subtitle: Text(
              '${'match.pre_match.round'.tr(namedArgs: {'round': '$round'})} · '
              '${isHome ? 'fixtures.home_venue_short'.tr() : 'fixtures.away_venue_short'.tr()}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            trailing: Text(
              played ? '$playerScore - $opponentScore' : 'fixtures.not_played_yet'.tr(), // localization-ok: numeric score
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: played ? AppColors.accent : AppColors.textSecondary,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            onTap: (played && fixture.matchId != null)
                ? () => onTapPlayedFixture(round, fixture)
                : null,
          ),
        );
      },
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
