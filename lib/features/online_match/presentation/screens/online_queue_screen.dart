// EN: Online matchmaking screen (Faz 16, project doc's "online mod" —
//     deferred until every other feature in the plan shipped, per the
//     user's explicit request). "Ara" joins the queue; if the Worker pairs
//     us immediately (an opponent was already waiting), its HTTP response
//     already carries the finished result, so we navigate straight to the
//     reused FixtureDetailScreen (project doc: an online match is never
//     watched live — "Online maçlarda /home/match/live/*'a hiç girilmez").
//     Otherwise we show a waiting state and listen for a fresh
//     onlineMatchHistory document to appear (a later club joining pairs
//     with us — see online_match_repository.dart's header for why no
//     second HTTP call is needed on this side).
// TR: Online eşleştirme ekranı (Faz 16, proje dokümanının "online mod"u —
//     kullanıcının açık isteğine göre plandaki her diğer özellik teslim
//     edilene kadar ertelendi). "Ara", kuyruğa katılır; Worker bizi hemen
//     eşleştirirse (zaten bekleyen bir rakip vardı), HTTP yanıtı zaten
//     bitmiş sonucu taşır, bu yüzden doğrudan yeniden kullanılan
//     FixtureDetailScreen'e yönlendiririz (proje dokümanı: bir online maç
//     asla canlı izlenmez — "Online maçlarda /home/match/live/*'a hiç
//     girilmez"). Aksi halde bir bekleme durumu gösteririz ve taze bir
//     onlineMatchHistory dokümanının belirmesini dinleriz (daha sonra
//     katılan bir kulüp bizimle eşleşir — bu tarafta neden ikinci bir HTTP
//     çağrısına gerek olmadığı için online_match_repository.dart'ın
//     başlığına bakın).
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/club/presentation/providers/club_providers.dart';
import 'package:tactic_master/features/match/domain/models/match_result.dart';
import 'package:tactic_master/features/online_match/presentation/providers/online_match_providers.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/presentation/providers/squad_providers.dart';

class OnlineQueueScreen extends ConsumerStatefulWidget {
  const OnlineQueueScreen({super.key});

  @override
  ConsumerState<OnlineQueueScreen> createState() => _OnlineQueueScreenState();
}

class _OnlineQueueScreenState extends ConsumerState<OnlineQueueScreen> {
  bool _isSearching = false;
  bool _isJoining = false;
  String? _error;
  String? _baselineMatchDocId;

  int _averageRating(List<Player> squad) {
    if (squad.isEmpty) return 50;
    final total = squad.fold<int>(0, (sum, p) => sum + p.overallRating);
    return total ~/ squad.length;
  }

  Future<void> _search() async {
    final club = ref.read(currentClubProvider).value;
    final squad = ref.read(currentSquadProvider).value;
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (club == null || squad == null || idToken == null) return;

    setState(() {
      _isJoining = true;
      _error = null;
    });

    try {
      // EN/TR: Capture what "the latest match" looked like right before
      // queuing, so a later snapshot (from watchLatestOnlineMatch) that
      // still shows this exact doc id means "still waiting," not
      // "matched."
      final baseline = await ref.read(onlineMatchRepositoryProvider).watchLatestOnlineMatch(club.id).first;
      _baselineMatchDocId = baseline?.$1;

      final outcome = await ref.read(onlineMatchRepositoryProvider).joinQueue(
            idToken: idToken,
            clubName: club.name,
            squadAverageRating: _averageRating(squad),
            leagueTypeCode: club.leagueType.code,
          );

      if (!mounted) return;

      if (outcome.matched && outcome.result != null) {
        context.push('/home/fixtures/detail', extra: outcome.result);
        return;
      }

      setState(() => _isSearching = true);
    } catch (_) {
      if (mounted) setState(() => _error = 'online_match.search_failed'.tr());
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<void> _cancel() async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId != null) {
      await ref.read(onlineMatchRepositoryProvider).leaveQueue(clubId);
    }
    if (mounted) setState(() => _isSearching = false);
  }

  void _onLatestMatchChanged(AsyncValue<(String, MatchResult)?> asyncValue) {
    final entry = asyncValue.value;
    if (!_isSearching || entry == null) return;
    if (entry.$1 == _baselineMatchDocId) return;

    setState(() => _isSearching = false);
    context.push('/home/fixtures/detail', extra: entry.$2);
  }

  @override
  Widget build(BuildContext context) {
    final clubId = FirebaseAuth.instance.currentUser?.uid;

    if (_isSearching && clubId != null) {
      ref.listen(
        _latestOnlineMatchProvider(clubId),
        (_, next) => _onLatestMatchChanged(next),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('online_match.title'.tr())),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.public, color: AppColors.accent, size: 28),
                ),
                const SizedBox(height: 16),
                if (_isSearching) ...[
                  const CircularProgressIndicator(color: AppColors.accent),
                  const SizedBox(height: 16),
                  Text(
                    'online_match.searching'.tr(),
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(onPressed: _cancel, child: Text('common.cancel'.tr())),
                ] else ...[
                  Text(
                    'online_match.intro'.tr(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isJoining ? null : _search,
                    child: _isJoining
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('online_match.search_button'.tr()),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _latestOnlineMatchProvider = StreamProvider.autoDispose.family<(String, MatchResult)?, String>(
  (ref, clubId) => ref.watch(onlineMatchRepositoryProvider).watchLatestOnlineMatch(clubId),
);
