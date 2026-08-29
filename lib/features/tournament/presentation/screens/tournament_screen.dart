// EN: Faz 19 — the online tournament screen, replacing Faz 16's
//     OnlineQueueScreen at the same /home/online-match route (see
//     router.dart and home_screen.dart's "Play Online" button, both
//     repointed here without changing the route path itself). A single
//     screen with clear state-based sections rather than a multi-screen
//     flow, per the project brief's own preference for "a clean single
//     screen... over an over-engineered multi-screen flow": not-eligible
//     gate, registration window (open/closed/already-registered), the
//     active bracket (my current round + opponent + next-kickoff
//     countdown, or my elimination result), and the finished season
//     (champion/runner-up banner + reward claim).
//
//     Drives the Worker's opportunistic /tournament/advance forward on
//     every open and every 20s while visible — the exact same "no server
//     cron, client pokes the schedule along" pattern already established by
//     facility_screen.dart's Timer.periodic (see that file's header for the
//     full rationale) — then reads the resulting Firestore state with plain
//     one-shot `.get()` calls rather than snapshot streams, since a
//     tournament's state only meaningfully changes at fixed 08:00/20:00
//     boundaries, not continuously.
// TR: Faz 19 — Faz 16'nın OnlineQueueScreen'inin yerini aynı
//     /home/online-match rotasında alan online turnuva ekranı (bkz.
//     router.dart ve home_screen.dart'ın "Online Oyna" butonu, ikisi de
//     rota yolunun kendisini değiştirmeden buraya yeniden yönlendirildi).
//     Proje brief'inin kendi "over-engineered çok ekranlı bir akış
//     yerine... temiz, tek bir ekran" tercihine göre, çok ekranlı bir akış
//     yerine açık durum-bazlı bölümlere sahip tek bir ekran: uygun
//     değil kapısı, kayıt penceresi (açık/kapalı/zaten-kayıtlı), aktif
//     braket (mevcut turum + rakibim + sonraki-kickoff geri sayımı, ya da
//     elenme sonucum), ve bitmiş sezon (şampiyon/ikincilik afişi + ödül
//     talebi).
//
//     Worker'ın fırsatçı /tournament/advance'ini her açılışta ve görünürken
//     her 20 saniyede bir ileri dürtür — facility_screen.dart'ın
//     Timer.periodic'inin zaten kurduğu tam olarak aynı "sunucu cron'u yok,
//     client programı ileri dürtüyor" deseni (tam gerekçe için o dosyanın
//     başlığına bakın) — sonra ortaya çıkan Firestore durumunu snapshot
//     stream'leri yerine düz tek seferlik `.get()` çağrılarıyla okur, çünkü
//     bir turnuvanın durumu sadece sabit 08:00/20:00 sınırlarında anlamlı
//     şekilde değişir, sürekli değil.
import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/club/domain/models/club.dart';
import 'package:tactic_master/features/club/presentation/providers/club_providers.dart';
import 'package:tactic_master/features/player/presentation/providers/squad_providers.dart';
import 'package:tactic_master/features/tournament/domain/models/tournament_match.dart';
import 'package:tactic_master/features/tournament/domain/models/tournament_registration.dart';
import 'package:tactic_master/features/tournament/domain/models/tournament_season.dart';
import 'package:tactic_master/features/tournament/domain/tournament_eligibility.dart';
import 'package:tactic_master/features/tournament/domain/tournament_math.dart';
import 'package:tactic_master/features/tournament/domain/tournament_rewards.dart';
import 'package:tactic_master/features/tournament/presentation/providers/tournament_providers.dart';

class TournamentScreen extends ConsumerStatefulWidget {
  const TournamentScreen({super.key});

  @override
  ConsumerState<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends ConsumerState<TournamentScreen> {
  bool _loading = true;
  bool _isRegistering = false;
  bool _isClaiming = false;
  String? _error;

  TournamentSeason? _season;
  TournamentRegistration? _myRegistration;
  TournamentMatch? _myMatch;
  bool _hasClaimedReward = false;

  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _refresh();
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) => _refresh());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    final repository = ref.read(tournamentRepositoryProvider);

    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (idToken != null) {
      await repository.pokeAdvanceIfDue(idToken);
    }

    final season = await repository.fetchLatestSeason();
    TournamentRegistration? registration;
    TournamentMatch? match;
    var claimed = false;

    if (season != null) {
      registration = await repository.fetchMyRegistration(season.id, clubId);
      match = await repository.fetchMyLatestMatch(season.id, clubId);
      if (season.status == TournamentSeasonStatus.finished &&
          (season.winnerId == clubId || season.runnerUpId == clubId)) {
        claimed = await repository.hasClaimedRewardPack(clubId, season.id);
      }
    }

    if (!mounted) return;
    setState(() {
      _season = season;
      _myRegistration = registration;
      _myMatch = match;
      _hasClaimedReward = claimed;
      _loading = false;
    });
  }

  Future<void> _register(Club club) async {
    final squad = ref.read(currentSquadProvider).value ?? const [];
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (idToken == null) return;

    final averageRating = squad.isEmpty
        ? 50
        : squad.fold<int>(0, (sum, p) => sum + p.overallRating) ~/ squad.length;

    setState(() {
      _isRegistering = true;
      _error = null;
    });
    try {
      await ref.read(tournamentRepositoryProvider).registerForTournament(
            idToken: idToken,
            clubName: club.name,
            squadAverageRating: averageRating,
          );
      await _refresh();
    } catch (_) {
      if (mounted) setState(() => _error = 'tournament.register_failed'.tr());
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  Future<void> _claimReward(String clubId, bool isWinner) async {
    final season = _season;
    if (season == null) return;

    setState(() => _isClaiming = true);
    try {
      await ref.read(tournamentRepositoryProvider).claimRewardPack(
            clubId: clubId,
            seasonId: season.id,
            reward: tournamentRewardFor(isWinner: isWinner),
          );
      await _refresh();
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clubAsync = ref.watch(currentClubProvider);

    return Scaffold(
      appBar: AppBar(title: Text('tournament.title'.tr())),
      body: clubAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
        data: (club) {
          if (club == null) return Center(child: Text('common.loading'.tr()));
          if (!isEligibleForTournament(club.leagueType)) return _NotEligibleView(club: club);
          if (_loading) return const Center(child: CircularProgressIndicator());
          return _buildContent(club);
        },
      ),
    );
  }

  Widget _buildContent(Club club) {
    final now = DateTime.now();
    final season = _season;

    if (season == null) {
      return _NoSeasonYetView(
        now: now,
        isRegistering: _isRegistering,
        error: _error,
        onRegister: () => _register(club),
      );
    }

    switch (season.status) {
      case TournamentSeasonStatus.registration:
        return _RegistrationPhaseView(
          season: season,
          registration: _myRegistration,
          isRegistering: _isRegistering,
          error: _error,
          onRegister: () => _register(club),
        );
      case TournamentSeasonStatus.active:
        return _ActivePhaseView(season: season, match: _myMatch, clubId: club.id);
      case TournamentSeasonStatus.finished:
        return _FinishedPhaseView(
          season: season,
          match: _myMatch,
          clubId: club.id,
          hasClaimedReward: _hasClaimedReward,
          isClaiming: _isClaiming,
          onClaim: (isWinner) => _claimReward(club.id, isWinner),
        );
    }
  }
}

// ---------------------------------------------------------------------
// Shared visual building blocks (mirrors facility_screen.dart's card
// styling — AppColors.surface container with a border, bold accent title).
// ---------------------------------------------------------------------

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text, {this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: AppColors.accent, size: 22),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _BodyText extends StatelessWidget {
  const _BodyText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: const TextStyle(color: AppColors.textSecondary, height: 1.4)),
    );
  }
}

String _formatDateTime(DateTime utc) {
  final local = utc.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(local.day)}.${two(local.month)} ${two(local.hour)}:${two(local.minute)}';
}

String _formatCountdown(Duration duration) {
  if (duration.isNegative) return '00:00:00';
  final days = duration.inDays;
  final hours = duration.inHours % 24;
  final minutes = duration.inMinutes % 60;
  if (days > 0) return 'tournament.countdown_days'.tr(namedArgs: {'days': '$days', 'hours': '$hours'});
  return 'tournament.countdown_hours'.tr(namedArgs: {'hours': '$hours', 'minutes': '$minutes'});
}

// ---------------------------------------------------------------------
// Not-eligible gate.
// ---------------------------------------------------------------------

class _NotEligibleView extends StatelessWidget {
  const _NotEligibleView({required this.club});
  final Club club;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionCard(children: [
          const _CardTitle('', icon: Icons.lock_outline),
          Text(
            'tournament.not_eligible_title'.tr(),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          _BodyText(
            'tournament.not_eligible_body'.tr(
              namedArgs: {'league': 'leagues.${club.leagueType.code}'.tr()},
            ),
          ),
        ]),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// No season document exists yet this cycle at all.
// ---------------------------------------------------------------------

class _NoSeasonYetView extends StatelessWidget {
  const _NoSeasonYetView({
    required this.now,
    required this.isRegistering,
    required this.error,
    required this.onRegister,
  });

  final DateTime now;
  final bool isRegistering;
  final String? error;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final sunday = currentCycleSundayStart(now);
    final window = registrationWindowFor(sunday);
    final isOpen = window.isOpenAt(now);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionCard(children: [
          _CardTitle('tournament.registration_section_title'.tr(), icon: Icons.emoji_events),
          _BodyText('tournament.intro'.tr()),
          const SizedBox(height: 16),
          if (isOpen) ...[
            FilledButton(
              onPressed: isRegistering ? null : onRegister,
              child: isRegistering
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('tournament.register_button'.tr()),
            ),
          ] else ...[
            Text(
              'tournament.registration_reopens_in'.tr(
                namedArgs: {'time': _formatCountdown(window.opensAt.add(const Duration(days: 7)).difference(now))},
              ),
              style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ]),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Registration phase (a season document exists and is open for entries).
// ---------------------------------------------------------------------

class _RegistrationPhaseView extends StatelessWidget {
  const _RegistrationPhaseView({
    required this.season,
    required this.registration,
    required this.isRegistering,
    required this.error,
    required this.onRegister,
  });

  final TournamentSeason season;
  final TournamentRegistration? registration;
  final bool isRegistering;
  final String? error;
  final VoidCallback onRegister;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isOpen = now.isBefore(season.registrationClosesAt);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionCard(children: [
          _CardTitle('tournament.registration_section_title'.tr(), icon: Icons.emoji_events),
          _BodyText('tournament.intro'.tr()),
          const SizedBox(height: 12),
          Text(
            'tournament.registration_window'.tr(namedArgs: {
              'opens': _formatDateTime(season.registrationOpensAt),
              'closes': _formatDateTime(season.registrationClosesAt),
            }),
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          if (registration != null) ...[
            Row(
              children: [
                const Icon(Icons.check_circle, color: AppColors.accent, size: 20),
                const SizedBox(width: 8),
                Text('tournament.already_registered'.tr(),
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'tournament.first_match_at'.tr(
                namedArgs: {'time': _formatCountdown(season.registrationClosesAt.difference(now))},
              ),
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ] else if (isOpen) ...[
            FilledButton(
              onPressed: isRegistering ? null : onRegister,
              child: isRegistering
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text('tournament.register_button'.tr()),
            ),
          ] else ...[
            Text('tournament.registration_closing'.tr(), style: const TextStyle(color: AppColors.textSecondary)),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
        ]),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Active phase (bracket is running).
// ---------------------------------------------------------------------

class _ActivePhaseView extends StatelessWidget {
  const _ActivePhaseView({required this.season, required this.match, required this.clubId});

  final TournamentSeason season;
  final TournamentMatch? match;
  final String clubId;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final match = this.match; // EN/TR: local copy so Dart can promote away the `?` below.

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionCard(children: [
          _CardTitle('tournament.bracket_section_title'.tr(), icon: Icons.emoji_events),
          _BodyText(
            'tournament.round_progress'.tr(
              namedArgs: {'current': '${season.currentRound}', 'total': '${season.totalRounds}'},
            ),
          ),
          const SizedBox(height: 16),
          if (match == null)
            Text('tournament.did_not_participate'.tr(), style: const TextStyle(color: AppColors.textSecondary))
          else if (!match.isPlayed) ...[
            Row(
              children: [
                const Icon(Icons.sports_soccer, color: AppColors.accent, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'tournament.opponent_label'.tr(namedArgs: {
                      'name': match.opponentIsBotFor(clubId)
                          ? 'tournament.bot_opponent_name'.tr(namedArgs: {'name': match.opponentNameFor(clubId)})
                          : match.opponentNameFor(clubId),
                    }),
                    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (season.currentRoundKickoffAt != null)
              Text(
                'tournament.next_match_in'.tr(
                  namedArgs: {'time': _formatCountdown(season.currentRoundKickoffAt!.difference(now))},
                ),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
          ] else ...[
            _MatchResultRow(match: match, clubId: clubId),
            const SizedBox(height: 8),
            Text('tournament.waiting_next_round'.tr(), style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ]),
      ],
    );
  }
}

class _MatchResultRow extends StatelessWidget {
  const _MatchResultRow({required this.match, required this.clubId});
  final TournamentMatch match;
  final String clubId;

  @override
  Widget build(BuildContext context) {
    final won = match.didWinFor(clubId) ?? false;
    return Row(
      children: [
        Icon(won ? Icons.emoji_events : Icons.close, color: won ? AppColors.accent : AppColors.warning, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            won
                ? 'tournament.result_win'.tr(namedArgs: {
                    'opponent': match.opponentNameFor(clubId),
                    'score': '${match.homeScore}-${match.awayScore}',
                  })
                : 'tournament.result_loss'.tr(namedArgs: {
                    'opponent': match.opponentNameFor(clubId),
                    'score': '${match.homeScore}-${match.awayScore}',
                  }),
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
// Finished phase (a champion has been crowned, or nobody registered).
// ---------------------------------------------------------------------

class _FinishedPhaseView extends StatelessWidget {
  const _FinishedPhaseView({
    required this.season,
    required this.match,
    required this.clubId,
    required this.hasClaimedReward,
    required this.isClaiming,
    required this.onClaim,
  });

  final TournamentSeason season;
  final TournamentMatch? match;
  final String clubId;
  final bool hasClaimedReward;
  final bool isClaiming;
  final ValueChanged<bool> onClaim;

  @override
  Widget build(BuildContext context) {
    final isChampion = season.winnerId == clubId;
    final isRunnerUp = season.runnerUpId == clubId;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionCard(children: [
          _CardTitle('tournament.finished_section_title'.tr(), icon: Icons.emoji_events),
          if (season.winnerId == null) ...[
            _BodyText('tournament.no_one_registered'.tr()),
          ] else ...[
            _BodyText(
              isChampion
                  ? 'tournament.champion_banner'.tr()
                  : isRunnerUp
                      ? 'tournament.runner_up_banner'.tr(namedArgs: {'name': season.winnerName ?? ''})
                      : match != null
                          ? 'tournament.eliminated_round'.tr(namedArgs: {'round': '${match!.round}'})
                          : 'tournament.did_not_participate'.tr(),
            ),
            const SizedBox(height: 8),
            Text(
              'tournament.champion_of_season'.tr(namedArgs: {'name': season.winnerName ?? ''}),
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            if (isChampion || isRunnerUp) ...[
              const SizedBox(height: 16),
              if (hasClaimedReward)
                Text('tournament.reward_claimed'.tr(),
                    style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold))
              else
                FilledButton(
                  onPressed: isClaiming ? null : () => onClaim(isChampion),
                  child: isClaiming
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text('tournament.claim_reward_button'.tr()),
                ),
            ],
          ],
        ]),
      ],
    );
  }
}
