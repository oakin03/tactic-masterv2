// EN: Home dashboard tab. Shows the club's name, current league and squad
//     size, sourced live from Firestore via clubProviders/squadProviders —
//     this is the first screen to prove the Player/Club domain models and
//     the starter-squad seeding work end to end (Phase 2). Also exposes a
//     temporary "Maç Oyna" entry point into the match flow (Phase 4) —
//     stands in for the fixture list until Phase 6 builds it. Faz 18 added
//     the daily-login reward card (see daily_reward_card.dart's header).
// TR: Ana sayfa dashboard sekmesi. Kulübün adını, mevcut ligini ve kadro
//     büyüklüğünü, Firestore'dan clubProviders/squadProviders üzerinden
//     canlı olarak gösterir — Player/Club domain modellerinin ve başlangıç
//     kadrosu seed'lemesinin uçtan uca çalıştığını kanıtlayan ilk ekran
//     (Faz 2). Ayrıca maç akışına (Faz 4) geçici bir "Maç Oyna" giriş noktası
//     sunar — Faz 6 fikstür listesini inşa edene kadar onun yerini tutar.
//     Faz 18, günlük giriş ödülü kartını ekledi (bkz. daily_reward_card.dart'ın
//     başlığı).
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../../club/presentation/providers/club_providers.dart';
import '../../../daily_reward/domain/models/daily_reward_state.dart';
import '../../../daily_reward/presentation/providers/daily_reward_providers.dart';
import '../../../daily_reward/presentation/widgets/daily_reward_card.dart';
import '../../../player/presentation/providers/squad_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isClaimingDailyReward = false;

  Future<void> _claimDailyReward() async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;

    setState(() => _isClaimingDailyReward = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final entry = await ref.read(dailyRewardRepositoryProvider).claim(clubId);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(
        content: Text(
          entry.isPack
              ? 'daily_reward.claimed_pack'.tr()
              : 'daily_reward.claimed_currency'.tr(),
        ),
      ));
    } catch (_) {
      // EN/TR: Already claimed today (race with another tap/device) — the
      // stream will reflect it momentarily, nothing more to do here.
    } finally {
      if (mounted) setState(() => _isClaimingDailyReward = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubAsync = ref.watch(currentClubProvider);
    final squadAsync = ref.watch(currentSquadProvider);
    final dailyReward = ref.watch(currentDailyRewardProvider).value ?? const DailyRewardState.initial();

    return Scaffold(
      appBar: AppBar(
        title: Text('home.title'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: clubAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            Center(child: Text('common.error_generic'.tr())),
        data: (club) {
          if (club == null) {
            return Center(child: Text('common.loading'.tr()));
          }

          final squadValueText = squadAsync.when(
            loading: () => '...', // localization-ok: transient loading placeholder, not user-facing copy
            error: (error, stackTrace) => '-', // localization-ok: transient error placeholder, not user-facing copy
            data: (squad) => '${squad.length}', // localization-ok: a plain count, not user-facing text
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.shield, color: AppColors.accent),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            club.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _InfoStat(
                            label: 'home.league_label'.tr(),
                            value:
                                '${'leagues.${club.leagueType.code}'.tr()} ${club.leagueLevel}',
                          ),
                        ),
                        Container(width: 1, height: 32, color: AppColors.border),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _InfoStat(
                            label: 'home.squad_label'.tr(),
                            value: squadValueText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              DailyRewardCard(
                state: dailyReward,
                isBusy: _isClaimingDailyReward,
                onClaim: _claimDailyReward,
              ),
              const SizedBox(height: 20),
              _SectionLabel(text: 'home_dashboard.quick_actions'.tr()),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => context.push('/home/match/pre'),
                icon: const Icon(Icons.sports_soccer),
                label: Text('home_dashboard.play_match'.tr()),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => context.push('/home/online-match'),
                icon: const Icon(Icons.emoji_events),
                label: Text('home_dashboard.play_online'.tr()),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// EN: A label/value pair used inside [_ClubSummaryCard]-style containers —
/// the label in muted [AppColors.textSecondary], the value bold in
/// [AppColors.accent] so key figures (league, squad size) pop the same way
/// the tactics screen highlights its "OVR"/"Kondisyon" numbers.
/// TR: [_ClubSummaryCard] tarzı konteynerler içinde kullanılan bir
/// etiket/değer çifti — etiket soluk [AppColors.textSecondary] ile, değer
/// ise kalın [AppColors.accent] ile, böylece önemli rakamlar (lig, kadro
/// büyüklüğü) taktik ekranının "OVR"/"Kondisyon" rakamlarını vurguladığı
/// gibi öne çıkar.
class _InfoStat extends StatelessWidget {
  const _InfoStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: AppColors.textSecondary,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.accent,
          ),
        ),
      ],
    );
  }
}

/// EN: Bold, letter-spaced caps section header — mirrors
/// tactics_screen.dart's `_SectionHeader` so section titles read consistently
/// across the app's dashboard-style screens.
/// TR: Kalın, harf aralıklı büyük harfli bölüm başlığı — bölüm başlıklarının
/// uygulamanın dashboard tarzı ekranları genelinde tutarlı görünmesi için
/// tactics_screen.dart'ın `_SectionHeader`'ını yansıtır.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: AppColors.accent,
        letterSpacing: 0.5,
      ),
    );
  }
}
