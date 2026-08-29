// EN: Fixture detail screen (project doc section 5.1): two tabs — Genel
//     Bakış (minute-by-minute events, section 5.2) and İstatistik (the same
//     9 tracked stats as the live match, section 5.3, reusing StatsTabView).
//     Reached with the already-loaded MatchResult passed via GoRouter's
//     `extra` from the fixtures list, so no second Firestore read is needed.
// TR: Fikstür detay ekranı (proje dokümanı bölüm 5.1): iki sekme — Genel
//     Bakış (dakika dakika olaylar, bölüm 5.2) ve İstatistik (canlı maçtaki
//     aynı 9 istatistik, bölüm 5.3, StatsTabView'i yeniden kullanır).
//     Fikstür listesinden GoRouter'ın `extra`'sı üzerinden zaten yüklenmiş
//     MatchResult ile açılır, bu yüzden ikinci bir Firestore okumasına
//     gerek yoktur.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../club/presentation/providers/club_providers.dart';
import '../../../match/domain/models/match_result.dart';
import '../../../match/live_match/stats_tab/presentation/widgets/stats_tab_view.dart';
import '../../../match/presentation/widgets/match_event_list.dart';

class FixtureDetailScreen extends ConsumerWidget {
  const FixtureDetailScreen({super.key, required this.result});

  final MatchResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubName = ref.watch(currentClubProvider).value?.name ?? '';

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            '${result.homeScore} - ${result.awayScore}  ${result.opponentName}', // localization-ok: score + club name
          ),
          bottom: TabBar(
            tabs: [
              Tab(text: 'fixtures.overview'.tr()),
              Tab(text: 'fixtures.statistics'.tr()),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            MatchEventList(
              events: result.events,
              homeName: clubName,
              awayName: result.opponentName,
              emptyPlaceholder: Center(child: Text('match.no_events_yet'.tr())),
            ),
            StatsTabView(stats: result.stats),
          ],
        ),
      ),
    );
  }
}
