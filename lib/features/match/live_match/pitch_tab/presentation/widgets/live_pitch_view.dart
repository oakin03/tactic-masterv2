// EN: The "Saha" tab of the live match screen (project doc section 3):
//     shows the scoreboard, the running minute, the dynamic momentum bar
//     (Faz 12 — replaced the old bouncing-ball pitch animation, see
//     match_momentum_bar.dart), a read-only pitch of the player's own
//     starting XI (tap a card to open its profile overlay), and a scrollable
//     event log (goals and cards revealed as the simulated minute reaches
//     them).
// TR: Canlı maç ekranının "Saha" sekmesi (proje dokümanı bölüm 3): skor
//     tablosunu, akan dakikayı, dinamik momentum barını (Faz 12 — eski
//     zıplayan-top saha animasyonunun yerini aldı, bkz.
//     match_momentum_bar.dart), oyuncunun kendi ilk 11'inin salt okunur
//     sahasını (bir karta dokunmak profil overlay'ini açar) ve simüle edilen
//     dakika onlara ulaştıkça açığa çıkan bir olay günlüğünü (gol ve
//     kartlar) gösterir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/widgets/player_profile_sheet.dart';
import 'package:tactic_master/features/match/domain/models/match_event.dart';
import 'package:tactic_master/features/match/presentation/widgets/match_event_list.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';

import 'match_momentum_bar.dart';
import 'match_pitch_players.dart';

class LivePitchView extends StatelessWidget {
  const LivePitchView({
    super.key,
    required this.homeName,
    required this.awayName,
    required this.homeScore,
    required this.awayScore,
    required this.currentMinute,
    required this.isFinished,
    required this.events,
    required this.homeLineup,
    required this.homePlayersById,
    required this.strengthDiff,
    required this.momentumSeed,
  });

  final String homeName;
  final String awayName;
  final int homeScore;
  final int awayScore;
  final int currentMinute;
  final bool isFinished;
  final List<MatchEvent> events;
  final Lineup homeLineup;
  final Map<String, Player> homePlayersById;
  final double strengthDiff;
  final int momentumSeed;

  @override
  Widget build(BuildContext context) {
    // EN: SingleChildScrollView rather than a plain Column — the formation
    //     pitch below needs real vertical room (same aspect ratio as the
    //     tactics screen's PitchView) that a fixed-height TabBarView pane
    //     can't always spare on shorter devices; scrolling the whole tab
    //     avoids an overflow instead of trying to squeeze everything to fit,
    //     and the event list below gets a bounded height (its own internal
    //     scroll) rather than an Expanded that a scrollable parent can't
    //     give it.
    // TR: Düz bir Column yerine SingleChildScrollView — aşağıdaki formasyon
    //     sahasının gerçek dikey alana ihtiyacı var (taktik ekranının
    //     PitchView'ıyla aynı en-boy oranı), ve sabit yükseklikli bir
    //     TabBarView paneli bunu daha kısa cihazlarda her zaman
    //     karşılayamaz; tüm sekmeyi kaydırmak, her şeyi sığdırmaya
    //     çalışmak yerine bir taşmayı önler, ve aşağıdaki olay listesi,
    //     kaydırılabilir bir üst öğenin veremeyeceği bir Expanded yerine
    //     sınırlı bir yükseklik (kendi iç kaydırması) alır.
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: Text(
                        homeName,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                    Text(
                      '$homeScore - $awayScore', // localization-ok: numeric score
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: AppColors.accent,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Expanded(
                      child: Text(
                        awayName,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isFinished ? 'match.full_time'.tr() : "$currentMinute'",
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          MatchMomentumBar(minute: currentMinute, strengthDiff: strengthDiff, seed: momentumSeed),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: MatchPitchPlayers(
              lineup: homeLineup,
              playersById: homePlayersById,
              onPlayerTap: (player) => showPlayerProfileSheet(context, player),
            ),
          ),
          const Divider(height: 24),
          SizedBox(
            height: 260,
            child: MatchEventList(
              events: events,
              homeName: homeName,
              awayName: awayName,
              emptyPlaceholder: Center(child: Text('match.no_events_yet'.tr())),
            ),
          ),
        ],
      ),
    );
  }
}
