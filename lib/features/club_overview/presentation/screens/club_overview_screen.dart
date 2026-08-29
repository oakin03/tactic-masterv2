// EN: Club overview screen (project doc section 7): two separate tables —
//     Offline and Online — each showing the 7 tracked stats (total matches,
//     wins, draws, losses, win percentage, goals for, goals against).
//     Online stats always read as zero for now since no online match path
//     exists yet (see ClubStatsRepository) — that's expected, not a bug.
// TR: Kulüp genel bakış ekranı (proje dokümanı bölüm 7): iki ayrı tablo —
//     Offline ve Online — her biri takip edilen 7 istatistiği (toplam maç,
//     galibiyet, beraberlik, mağlubiyet, galibiyet yüzdesi, atılan gol,
//     yenilen gol) gösterir. Online istatistikler şimdilik her zaman sıfır
//     okunur çünkü henüz bir online maç yolu yok (bkz. ClubStatsRepository)
//     — bu beklenen bir durumdur, hata değildir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/club/domain/models/club_stats.dart';
import 'package:tactic_master/features/club/presentation/providers/club_stats_providers.dart';
import 'package:tactic_master/features/club_identity/domain/models/club_identity.dart';
import 'package:tactic_master/features/club_identity/presentation/providers/club_identity_providers.dart';
import 'package:tactic_master/features/club_identity/presentation/widgets/club_crest_widget.dart';
import 'package:tactic_master/features/club_identity/presentation/widgets/club_kit_widget.dart';

class ClubOverviewScreen extends ConsumerWidget {
  const ClubOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offlineAsync = ref.watch(currentOfflineStatsProvider);
    final onlineAsync = ref.watch(currentOnlineStatsProvider);
    final identity = ref.watch(currentClubIdentityProvider).value ?? ClubIdentity.initial();

    return Scaffold(
      appBar: AppBar(title: Text('club_overview.title'.tr())),
      body: offlineAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
        data: (offlineStats) => onlineAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
          data: (onlineStats) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _IdentityCard(identity: identity),
              const SizedBox(height: 16),
              _StatsTable(title: 'club_overview.offline'.tr(), stats: offlineStats),
              const SizedBox(height: 24),
              _StatsTable(title: 'club_overview.online'.tr(), stats: onlineStats),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () => context.push('/home/club-history'),
                child: Text('club_history.title'.tr()),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push('/home/facilities'),
                child: Text('club_overview.facilities_button'.tr()),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push('/home/achievements'),
                child: Text('club_overview.achievements_button'.tr()),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => context.push('/home/league-overview'),
                child: Text('club_overview.league_overview_button'.tr()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// EN: View-only summary of the club's crest + home/away kits (project
/// doc's club identity system) — no edit button here by design, the
/// choice is made once at first-time setup (see
/// ClubIdentitySetupScreen's header for why the underlying save method
/// stays reusable for a future paid "change" flow anyway).
/// TR: Kulübün amblemi + ev sahibi/deplasman formalarının salt görüntüleme
/// özeti (proje dokümanının kulüp kimliği sistemi) — bilerek burada bir
/// düzenle butonu yok, seçim ilk kurulumda bir kez yapılır (yine de
/// altındaki kaydetme metodunun ileride ücretli bir "değiştir" akışı için
/// neden yeniden kullanılabilir kaldığı için ClubIdentitySetupScreen'in
/// başlığına bakın).
class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.identity});

  final ClubIdentity identity;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'club_overview.identity_title'.tr(),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ClubCrestWidget(crest: identity.crest, size: 72),
              ClubKitWidget(kit: identity.homeKit, width: 64),
              ClubKitWidget(kit: identity.awayKit, width: 64),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatsTable extends StatelessWidget {
  const _StatsTable({required this.title, required this.stats});

  final String title;
  final ClubStats stats;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('club_overview.total_matches'.tr(), '${stats.totalMatches}'),
      ('club_overview.wins'.tr(), '${stats.wins}'),
      ('club_overview.draws'.tr(), '${stats.draws}'),
      ('club_overview.losses'.tr(), '${stats.losses}'),
      (
        'club_overview.win_percentage'.tr(),
        '${stats.winPercentage.toStringAsFixed(1)}%', // localization-ok: numeric percentage
      ),
      ('club_overview.goals_for'.tr(), '${stats.goalsFor}'),
      ('club_overview.goals_against'.tr(), '${stats.goalsAgainst}'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          const SizedBox(height: 4),
          for (final (label, value) in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: const TextStyle(color: AppColors.textSecondary)),
                  Text(
                    value,
                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.accent),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
