// EN: Developer/self-test tools screen (Faz 15, project doc's "developer
//     sayfası" — recalled from the original design doc but never built in
//     the 0-9 phase plan). Only reachable via SettingsScreen's
//     "Geliştirici Araçları" section, which is itself only rendered when
//     `kDebugMode` is true — hidden entirely in release builds. This
//     screen re-checks `kDebugMode` on its own build() too (defense in
//     depth: a Scaffold saying "not available" costs nothing and means
//     this screen is safe even if it were ever reached some other way).
//
//     IMPORTANT SECURITY NOTE, since the project plan's original wording
//     imagined this page granting diamonds for self-testing: `kDebugMode`
//     is a Dart COMPILE-TIME constant baked into the client binary — it
//     has no server-side meaning whatsoever. Firestore security rules
//     evaluate a request with no idea whether it came from a debug or
//     release build (or, for that matter, a raw REST/gRPC call bypassing
//     the app entirely). Any Firestore rule that let a client write
//     increase wallet.diamonds — "only in debug", as the plan first
//     imagined — would in reality let EVERY client, debug or release,
//     mint unlimited diamonds for free, because the rule has no way to
//     tell the two apart. That would defeat the entire point of
//     firestore.rules' diamonds protection (see that rule's header
//     comment) and the real-money Cloudflare Worker Faz 8 built specifically
//     so diamonds could only ever come from a verified purchase. So this
//     screen deliberately does NOT offer a diamond grant at all — every
//     action below only touches fields that were already safely
//     client-writable before this screen existed (softCurrency, XP,
//     currentLeague, re-seeding a squad).
//
// TR: Geliştirici/kendine test araçları ekranı (Faz 15, proje dokümanının
//     "developer sayfası" — orijinal tasarım dokümanından hatırlanan ama
//     0-9 faz planında hiç kurulmamıştı). Sadece SettingsScreen'in
//     "Geliştirici Araçları" bölümünden ulaşılabilir, ki o da sadece
//     `kDebugMode` true iken render edilir — release build'lerde tamamen
//     gizli. Bu ekran kendi build()'inde de `kDebugMode`'u tekrar kontrol
//     eder (derinlemesine savunma: "kullanılamıyor" diyen bir Scaffold'un
//     hiçbir maliyeti yok ve bu ekranı başka bir yoldan ulaşılsa bile
//     güvenli kılar).
//
//     ÖNEMLİ GÜVENLİK NOTU, çünkü proje planının orijinal ifadesi bu
//     sayfanın kendine test için elmas vermesini hayal etti: `kDebugMode`,
//     client binary'sine gömülü bir Dart DERLEME-ZAMANI sabitidir —
//     sunucu tarafında hiçbir anlamı yoktur. Firestore güvenlik kuralları
//     bir isteği değerlendirirken onun bir debug mü release build'inden
//     mi (ya da uygulamayı tamamen atlayan düz bir REST/gRPC çağrısından
//     mı) geldiğine dair hiçbir fikre sahip değildir. Bir client
//     yazmasının wallet.diamonds'ı artırmasına izin veren herhangi bir
//     Firestore kuralı — planın ilk hayal ettiği gibi "sadece debug'ta" —
//     gerçekte HER client'ın, debug ya da release, sınırsız elmas
//     basmasına izin verirdi, çünkü kural ikisini ayırt edemez. Bu,
//     firestore.rules'ın diamonds korumasının (o kuralın başlık yorumuna
//     bakın) ve elmasın sadece doğrulanmış bir satın almadan gelebilmesi
//     için Faz 8'in özellikle kurduğu gerçek para Cloudflare Worker'ının
//     tüm amacını boşa çıkarırdı. Bu yüzden bu ekran bilerek elmas verme
//     sunmuyor — aşağıdaki her aksiyon sadece bu ekran var olmadan önce
//     zaten güvenle client tarafından yazılabilir olan alanlara dokunuyor
//     (softCurrency, XP, currentLeague, bir kadroyu yeniden tohumlama).
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';
import 'package:tactic_master/features/club/presentation/providers/club_providers.dart';
import 'package:tactic_master/features/developer/presentation/providers/developer_providers.dart';
import 'package:tactic_master/features/match/presentation/providers/match_providers.dart';
import 'package:tactic_master/features/player/presentation/providers/squad_providers.dart';
import 'package:tactic_master/features/season_pass/presentation/providers/season_pass_providers.dart';

class DeveloperScreen extends ConsumerStatefulWidget {
  const DeveloperScreen({super.key});

  @override
  ConsumerState<DeveloperScreen> createState() => _DeveloperScreenState();
}

class _DeveloperScreenState extends ConsumerState<DeveloperScreen> {
  bool _isBusy = false;
  LeagueType _selectedType = LeagueType.bronze;
  int _selectedLevel = 5;

  String? get _clubId => FirebaseAuth.instance.currentUser?.uid;

  Future<void> _run(Future<void> Function(String clubId) action) async {
    final clubId = _clubId;
    if (clubId == null || _isBusy) return;
    setState(() => _isBusy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action(clubId);
      messenger.showSnackBar(SnackBar(content: Text('developer.action_done'.tr())));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('developer.action_failed'.tr())));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _setLeague() async {
    await _run((clubId) async {
      final club = ref.read(currentClubProvider).value;
      await ref.read(developerRepositoryProvider).setLeague(
            clubId,
            type: _selectedType,
            level: _selectedLevel,
          );
      await ref.read(leagueSeasonServiceProvider).ensureSeasonExists(
            clubId: clubId,
            clubName: club?.name ?? '',
            leagueType: _selectedType,
            leagueLevel: _selectedLevel,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return Scaffold(
        appBar: AppBar(title: Text('developer.title'.tr())),
        body: Center(child: Text('developer.not_available'.tr())),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('developer.title'.tr())),
      body: ListView(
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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'developer.diamonds_note'.tr(),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _run((clubId) => ref.read(developerRepositoryProvider).grantSoftCurrency(clubId, 1000)),
                  child: Text('developer.grant_soft_currency'.tr()),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _run((clubId) => ref.read(seasonPassRepositoryProvider).addXp(clubId, 500)),
                  child: Text('developer.grant_xp'.tr()),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _isBusy
                      ? null
                      : () => _run((clubId) => ref.read(squadRepositoryProvider).seedStarterSquad(clubId)),
                  child: Text('developer.reseed_squad'.tr()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'developer.set_league_title'.tr(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accent,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButton<LeagueType>(
                        isExpanded: true,
                        value: _selectedType,
                        dropdownColor: AppColors.surfaceElevated,
                        style: const TextStyle(color: AppColors.textPrimary),
                        items: [
                          for (final type in LeagueType.values)
                            DropdownMenuItem(value: type, child: Text('leagues.${type.code}'.tr())),
                        ],
                        onChanged: (value) => setState(() => _selectedType = value ?? _selectedType),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButton<int>(
                        isExpanded: true,
                        value: _selectedLevel,
                        dropdownColor: AppColors.surfaceElevated,
                        style: const TextStyle(color: AppColors.textPrimary),
                        items: [
                          for (var level = 1; level <= 5; level++)
                            DropdownMenuItem(value: level, child: Text('$level')), // localization-ok: numeric level
                        ],
                        onChanged: (value) => setState(() => _selectedLevel = value ?? _selectedLevel),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _isBusy ? null : _setLeague,
                  child: Text('developer.set_league_button'.tr()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
