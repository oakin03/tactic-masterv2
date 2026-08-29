// EN: Faz 12 — the "change tactics mid-match" bottom sheet (project doc:
//     same tactics UI, but showing only the XI + bench, never reserve).
//     Reuses the exact pitch/bench drag-and-drop widgets and Lineup methods
//     the Faz 10 tactics screen already has (PitchView, PlayerStrip,
//     withSwappedSlots/withPlayerAssignedToSlot/withPlayerMovedToBench) —
//     nothing new to learn for a player who already used the tactics
//     screen. Deliberately does NOT persist to Firestore and does NOT
//     affect [MatchResult] for the match in progress: MatchEngine.simulate
//     already computed the whole match's outcome up front at screen entry
//     (see live_match_screen.dart's initState), so this is documented,
//     scoped-down UI-only placeholder for now — a future match-engine
//     iteration could make a mid-match swap actually shift the rest of the
//     simulation.
// TR: Faz 12 — "maç ortasında taktik değiştir" alt sayfası (proje
//     dokümanı: aynı taktik UI, ama sadece ilk 11 + yedek gösterilir, asla
//     rezerv). Faz 10 taktik ekranının zaten sahip olduğu tam saha/yedek
//     sürükle-bırak widget'larını ve Lineup metotlarını (PitchView,
//     PlayerStrip, withSwappedSlots/withPlayerAssignedToSlot/
//     withPlayerMovedToBench) yeniden kullanır — taktik ekranını zaten
//     kullanmış bir oyuncu için öğrenecek yeni bir şey yok. Bilerek
//     Firestore'a kaydetmez ve devam eden maçın [MatchResult]'ını
//     ETKİLEMEZ: MatchEngine.simulate zaten ekrana girişte maçın tüm
//     sonucunu baştan hesapladı (bkz. live_match_screen.dart'ın initState'i),
//     bu yüzden bu, şimdilik belgelenmiş, kapsamı daraltılmış, sadece-UI bir
//     yer tutucudur — gelecekteki bir maç motoru iyileştirmesi, maç ortası
//     bir değişikliğin simülasyonun geri kalanını gerçekten etkilemesini
//     sağlayabilir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';
import 'package:tactic_master/features/tactics/presentation/widgets/pitch_view.dart';
import 'package:tactic_master/features/tactics/presentation/widgets/player_strip.dart';

Future<Lineup?> showMidMatchTacticsSheet(
  BuildContext context, {
  required Lineup lineup,
  required List<Player> squad,
}) {
  return showModalBottomSheet<Lineup>(
    context: context,
    isScrollControlled: true,
    builder: (context) => _MidMatchTacticsSheet(lineup: lineup, squad: squad),
  );
}

class _MidMatchTacticsSheet extends StatefulWidget {
  const _MidMatchTacticsSheet({required this.lineup, required this.squad});

  final Lineup lineup;
  final List<Player> squad;

  @override
  State<_MidMatchTacticsSheet> createState() => _MidMatchTacticsSheetState();
}

class _MidMatchTacticsSheetState extends State<_MidMatchTacticsSheet> {
  late Lineup _pending = widget.lineup;

  void _onSlotDrop(String playerId, String slotId) {
    final sourceSlotId = _pending.slotIdOf(playerId);
    setState(() {
      _pending = sourceSlotId != null
          ? _pending.withSwappedSlots(sourceSlotId, slotId)
          : _pending.withPlayerAssignedToSlot(playerId, slotId);
    });
  }

  void _onBenchDrop(String playerId) {
    setState(() => _pending = _pending.withPlayerMovedToBench(playerId));
  }

  @override
  Widget build(BuildContext context) {
    final playersById = {for (final p in widget.squad) p.id: p};
    final benchPlayers = _pending.benchPlayerIds
        .map((id) => playersById[id])
        .whereType<Player>()
        .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'match.mid_match_tactics.title'.tr(),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'match.mid_match_tactics.note'.tr(),
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            PitchView(lineup: _pending, playersById: playersById, onSlotDrop: _onSlotDrop),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'tactics.bench'.tr(),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            PlayerStrip(players: benchPlayers, onDrop: _onBenchDrop),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_pending),
                child: Text('match.mid_match_tactics.apply'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
