// EN: Tactics screen (project doc section 2.1, redesigned Faz 17 to match a
//     reference screenshot the project owner supplied almost 1:1): a top
//     summary card (mentality + formation + a squad-average-stamina
//     "Kondisyon" bar), the pitch with the starting XI, a row of 4 quick-
//     tactic launcher chips (Mentalite/Sertlik/Pres/Pas Stili — see
//     tactic_quick_settings_bar.dart's header for why this replaced the old
//     "Oyun Stili" single-select row), the bench and reserve strips below it
//     (Faz 10 — bench is an explicit, manually-curated list capped at
//     [benchSlotCount]; reserve is simply everyone else not in the XI or
//     bench), a formation picker (now an AppBar pill, matching the
//     reference), a "Taktik" button opening the settings sub-screen (now
//     just auto-substitution — see tactics_settings_screen.dart's header),
//     and Confirm/Cancel actions. Edits are held in local state (_pending)
//     and only written to Firestore when Confirm is pressed; Cancel
//     discards them by re-seeding from the last saved value.
// TR: Taktik ekranı (proje dokümanı bölüm 2.1, Faz 17'de proje sahibinin
//     verdiği bir referans ekran görüntüsüne neredeyse birebir uyacak
//     şekilde yeniden tasarlandı): üstte bir özet kartı (mentalite +
//     formasyon + kadro-ortalama-dayanıklılık "Kondisyon" barı), ilk 11'i
//     gösteren saha, 4 hızlı-taktik çipi satırı (Mentalite/Sertlik/Pres/Pas
//     Stili — bunun eski "Oyun Stili" tekli-seçim satırının yerine neden
//     geçtiği için bkz. tactic_quick_settings_bar.dart'ın başlığı), altında
//     yedek ve rezerv şeritleri (Faz 10 — yedek [benchSlotCount] ile
//     sınırlı açık, elle düzenlenen bir liste; rezerv sadece ilk 11'de ya da
//     yedekte olmayan herkes), bir formasyon seçici (artık referansla
//     eşleşen bir AppBar hapı), ayarlar alt ekranını açan bir "Taktik"
//     butonu (artık sadece otomatik değişim — bkz.
//     tactics_settings_screen.dart'ın başlığı) ve Onayla/İptal aksiyonları.
//     Değişiklikler yerel state'te (_pending) tutulur ve sadece Onayla'ya
//     basıldığında Firestore'a yazılır; İptal, son kaydedilen değerden
//     yeniden tohumlayarak bunları geri alır.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../../player/domain/models/player.dart';
import '../../../player/presentation/providers/squad_providers.dart';
import '../../domain/models/formation.dart';
import '../../domain/models/lineup.dart';
import '../providers/tactics_providers.dart';
import '../widgets/formation_selector_sheet.dart';
import '../widgets/pitch_view.dart';
import '../widgets/player_strip.dart';
import '../widgets/tactic_quick_settings_bar.dart';

class TacticsScreen extends ConsumerStatefulWidget {
  const TacticsScreen({super.key});

  @override
  ConsumerState<TacticsScreen> createState() => _TacticsScreenState();
}

class _TacticsScreenState extends ConsumerState<TacticsScreen> {
  Lineup? _pending;
  bool _isSaving = false;

  Future<void> _confirm() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final lineup = _pending;
    if (uid == null || lineup == null) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(tacticsRepositoryProvider).saveLineup(uid, lineup);
      messenger.showSnackBar(SnackBar(content: Text('tactics.save_success'.tr())));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('tactics.save_failed'.tr())));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _cancel() {
    // EN: Drop the local edits; the next build re-seeds _pending from the
    //     last value the Firestore stream emitted (see the `_pending ??=`
    //     below).
    // TR: Yerel değişiklikleri at; bir sonraki build, _pending'i Firestore
    //     stream'inin en son yaydığı değerden yeniden tohumlar (aşağıdaki
    //     `_pending ??=`e bakın).
    setState(() => _pending = null);
  }

  Future<void> _pickFormation(List<Player> squad) async {
    final current = _pending;
    if (current == null) return;

    final formation = await showFormationSelectorSheet(
      context,
      currentFormationId: current.formationId,
    );
    if (formation != null) {
      setState(() => _pending = current.withFormation(formation, squad));
    }
  }

  Future<void> _openTacticsSettings() async {
    final current = _pending;
    if (current == null) return;

    final result = await context.push<Lineup>('/home/tactics/settings', extra: current);
    if (result != null) {
      setState(() => _pending = result);
    }
  }

  void _onSlotDrop(String playerId, String slotId) {
    final current = _pending;
    if (current == null) return;

    final sourceSlotId = current.slotIdOf(playerId);
    setState(() {
      _pending = sourceSlotId != null
          ? current.withSwappedSlots(sourceSlotId, slotId)
          : current.withPlayerAssignedToSlot(playerId, slotId);
    });
  }

  void _onBenchDrop(String playerId) {
    final current = _pending;
    if (current == null) return;
    setState(() => _pending = current.withPlayerMovedToBench(playerId));
  }

  void _onReserveDrop(String playerId) {
    final current = _pending;
    if (current == null) return;
    setState(() => _pending = current.withPlayerMovedToReserve(playerId));
  }

  @override
  Widget build(BuildContext context) {
    final squadAsync = ref.watch(currentSquadProvider);
    final lineupAsync = ref.watch(currentLineupProvider);

    // EN: Seed `_pending` here, BEFORE the Scaffold/AppBar are constructed
    //     below — not inside a nested `.when(data: ...)` callback the way
    //     an earlier version of this screen did. Widget constructor
    //     arguments (here, AppBar's `actions`) are evaluated in the order
    //     they're written, and `actions` was written before `body`, so
    //     seeding `_pending` only inside `body`'s data callback left the
    //     "Taktik" button reading a still-null `_pending` on the very
    //     first frame and rendering permanently disabled until some other
    //     rebuild happened to occur. Computing it eagerly here, as plain
    //     sequential Dart rather than nested widget-tree callbacks, makes
    //     the ordering bug structurally impossible.
    // TR: `_pending`'i BURADA, aşağıdaki Scaffold/AppBar inşa edilmeden
    //     ÖNCE tohumla — bu ekranın önceki bir sürümünün yaptığı gibi
    //     iç içe bir `.when(data: ...)` callback'i içinde değil. Widget
    //     constructor argümanları (burada, AppBar'ın `actions`'ı) yazıldığı
    //     sırada değerlendirilir, ve `actions`, `body`'den önce yazılmıştı,
    //     bu yüzden `_pending`'i sadece `body`'nin data callback'i içinde
    //     tohumlamak, "Taktik" butonunun ilk frame'de hâlâ null olan bir
    //     `_pending` okumasına ve başka bir rebuild olana kadar kalıcı
    //     olarak devre dışı render edilmesine yol açıyordu. Bunu burada,
    //     iç içe widget-tree callback'leri yerine düz sıralı Dart kodu
    //     olarak istekli hesaplamak, bu sıralama hatasını yapısal olarak
    //     imkansız kılar.
    final squad = squadAsync.value;
    if (squad != null && !squadAsync.isLoading && !lineupAsync.isLoading) {
      _pending ??= (lineupAsync.value ?? Lineup.initial(kFormations.first, squad))
          .withBenchFilledIfEmpty(squad);
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('tactics.title'.tr()),
            Text(
              'tactics.formation'.tr(),
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          if (squad != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: GestureDetector(
                onTap: () => _pickFormation(squad),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'tactics.select_tactic'.tr(),
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.expand_more, size: 16, color: AppColors.textSecondary),
                    ],
                  ),
                ),
              ),
            ),
          TextButton.icon(
            onPressed: _pending == null ? null : _openTacticsSettings,
            icon: const Icon(Icons.settings),
            label: Text('tactics.settings_button'.tr()),
          ),
        ],
      ),
      body: squadAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
        data: (squad) => lineupAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Center(child: Text('common.error_generic'.tr())),
          data: (savedLineup) {
            final lineup = _pending!;

            final playersById = {for (final p in squad) p.id: p};
            final startingXI = lineup.slotAssignments.values
                .map((id) => playersById[id])
                .whereType<Player>()
                .toList();
            final benchPlayers = lineup.benchPlayerIds
                .map((id) => playersById[id])
                .whereType<Player>()
                .toList();
            final reservePlayers =
                squad.where((p) => lineup.isInReserve(p.id)).toList();

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          child: _SummaryCard(lineup: lineup, startingXI: startingXI),
                        ),
                        const SizedBox(height: 4),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: PitchView(
                            lineup: lineup,
                            playersById: playersById,
                            onSlotDrop: _onSlotDrop,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TacticQuickSettingsBar(
                          lineup: lineup,
                          onChanged: (updated) => setState(() => _pending = updated),
                        ),
                        const SizedBox(height: 16),
                        _SectionHeader(text: 'tactics.bench'.tr(), color: AppColors.accent),
                        PlayerStrip(
                          players: benchPlayers,
                          onDrop: _onBenchDrop,
                        ),
                        _SectionHeader(text: 'tactics.reserve'.tr(), color: AppColors.warning),
                        PlayerStrip(
                          players: reservePlayers,
                          onDrop: _onReserveDrop,
                        ),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _isSaving ? null : _cancel,
                            child: Text('common.cancel'.tr()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _isSaving ? null : _confirm,
                            child: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text('common.confirm'.tr()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: color, letterSpacing: 0.5),
        ),
      ),
    );
  }
}

/// EN: Mirrors the reference screenshot's top summary card: mentality on the
/// left, formation name on the right, and a "Kondisyon" bar below driven by
/// the starting XI's average [Player.stamina] — the closest existing field
/// to a literal fitness/condition metric (Player has no separate "condition"
/// field), so no schema change was needed to make this bar mean something
/// real rather than a decorative placeholder.
/// TR: Referans ekran görüntüsünün üst özet kartını yansıtır: solda
/// mentalite, sağda formasyon adı, altında ilk 11'in ortalama
/// [Player.stamina]'sından beslenen bir "Kondisyon" barı — gerçek bir
/// kondisyon/fitness metriğine en yakın mevcut alan (Player'da ayrı bir
/// "condition" alanı yok), bu yüzden bu barın süs amaçlı bir yer tutucu
/// yerine gerçek bir şey ifade etmesi için şema değişikliği gerekmedi.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.lineup, required this.startingXI});

  final Lineup lineup;
  final List<Player> startingXI;

  int get _averageStamina {
    if (startingXI.isEmpty) return 0;
    final total = startingXI.fold<int>(0, (sum, p) => sum + p.stamina);
    return (total / startingXI.length).round();
  }

  int get _averageRating {
    if (startingXI.isEmpty) return 0;
    final total = startingXI.fold<int>(0, (sum, p) => sum + p.overallRating);
    return (total / startingXI.length).round();
  }

  Color get _conditionColor {
    final value = _averageStamina;
    if (value >= 66) return AppColors.conditionHigh;
    if (value >= 33) return AppColors.conditionMedium;
    return AppColors.conditionLow;
  }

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
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.bolt, color: AppColors.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'tactics.mentality.${lineup.mentality.code}'.tr(),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    Text(
                      'tactics.aggression.${lineup.aggression.code}'.tr(),
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    lineup.formation.displayName,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.accent),
                  ),
                  Text(
                    'OVR $_averageRating', // localization-ok: abbreviation + numeric rating
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'tactics.condition'.tr(),
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.5),
              ),
              const Spacer(),
              Text(
                '$_averageStamina', // localization-ok: a plain number, not user-facing text
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: _conditionColor),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _averageStamina / 100,
              minHeight: 8,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: AlwaysStoppedAnimation(_conditionColor),
            ),
          ),
        ],
      ),
    );
  }
}
