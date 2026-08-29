// EN: Faz 12 — pre-match "both formations on one shared pitch" view (project
//     doc: home team on the top half, away team on the bottom half,
//     mirrored so the two sides face off across the halfway line). Reuses
//     each FormationSlot's existing fractional y (0.10 near the attacking
//     edge, 0.92 near the goalkeeper — see formation.dart) but rescales it
//     into just the top or bottom half: the home side's goalkeeper sits near
//     the very top edge and its attackers near the midline; the away side's
//     goalkeeper sits near the very bottom edge and its attackers near the
//     midline from below. The away squad (an ephemeral, never-persisted list
//     from MatchEngine.generateOpponentSquad) has no slot assignments of its
//     own, so it's zipped index-for-index with the 4-3-3 formation's slots —
//     generateOpponentSquad's fixed position order (GK, LB, CB, CB, RB, CDM,
//     CM, CM, LW, ST, RW) is deliberately identical to that formation's slot
//     order.
// TR: Faz 12 — maç öncesi "her iki dizilişi paylaşılan tek sahada gösterme"
//     görünümü (proje dokümanı: ev sahibi takım üstte, deplasman takımı
//     altta, iki taraf orta çizgide karşı karşıya gelecek şekilde ayna
//     simetride). Her FormationSlot'un mevcut kesirli y'sini (hücum
//     kenarına yakın 0.10, kaleciye yakın 0.92 — bkz. formation.dart) yeniden
//     kullanır ama sadece üst ya da alt yarıya ölçekler: ev sahibi tarafın
//     kalecisi en üst kenara, hücumcuları orta çizgiye yakın oturur;
//     deplasman tarafının kalecisi en alt kenara, hücumcuları alttan orta
//     çizgiye yakın oturur. Deplasman kadrosunun (MatchEngine.
//     generateOpponentSquad'dan gelen, geçici, asla kaydedilmeyen bir liste)
//     kendine ait slot ataması yoktur, bu yüzden 4-3-3 formasyonunun
//     slotlarıyla indeks indekse eşleştirilir — generateOpponentSquad'ın
//     sabit pozisyon sırası (GK, LB, CB, CB, RB, CDM, CM, CM, LW, ST, RW)
//     bilerek o formasyonun slot sırasıyla aynıdır.
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/widgets/pitch_background_painter.dart';
import 'package:tactic_master/core/widgets/player_card.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/tactics/domain/models/formation.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';

class DualTeamPitchView extends StatelessWidget {
  const DualTeamPitchView({
    super.key,
    required this.homeLineup,
    required this.homePlayersById,
    required this.awayStartingXI,
  });

  final Lineup homeLineup;
  final Map<String, Player> homePlayersById;
  final List<Player> awayStartingXI;

  @override
  Widget build(BuildContext context) {
    final awaySlots = kFormations.first.slots;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: AspectRatio(
        aspectRatio: 0.62,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final height = constraints.maxHeight;

            return CustomPaint(
              painter: const PitchBackgroundPainter(),
              child: Stack(
                children: [
                  for (final slot in homeLineup.formation.slots)
                    if (homePlayersById[homeLineup.playerIdAt(slot.id)] case final player?)
                      Positioned(
                        left: slot.x * width - 26,
                        top: (1 - slot.y) * 0.5 * height - 26,
                        width: 52,
                        child: PlayerCard(player: player, size: 32, nameColor: Colors.white),
                      ),
                  for (var i = 0; i < awayStartingXI.length && i < awaySlots.length; i++)
                    Positioned(
                      left: awaySlots[i].x * width - 26,
                      top: (0.5 + awaySlots[i].y * 0.5) * height - 26,
                      width: 52,
                      child: PlayerCard(player: awayStartingXI[i], size: 32, nameColor: Colors.white),
                    ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: height * 0.5 - 1,
                    child: Container(height: 2, color: Colors.white.withValues(alpha: 0.6)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
