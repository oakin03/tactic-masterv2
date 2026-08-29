// EN: Faz 12 — read-only pitch visualization for the live match screen's
//     Saha tab: lays the player's own starting XI out on their formation's
//     slots (same layout math as tactics/presentation/widgets/pitch_view.dart)
//     but with no drag targets — tapping a card opens the player profile
//     overlay (project doc's "oyuncu profil kartı") instead of moving
//     anyone. A separate, simpler widget rather than reusing PitchView
//     because PitchView's whole shape is built around editing (DragTarget/
//     LongPressDraggable), which doesn't apply once a match is running.
// TR: Faz 12 — canlı maç ekranının Saha sekmesi için salt okunur saha
//     görselleştirmesi: oyuncunun kendi ilk 11'ini formasyonunun slotlarına
//     yerleştirir (tactics/presentation/widgets/pitch_view.dart ile aynı
//     yerleşim matematiği) ama sürükleme hedefi yoktur — bir karta dokunmak,
//     birini taşımak yerine oyuncu profil overlay'ini açar (proje
//     dokümanının "oyuncu profil kartı"). PitchView'i yeniden kullanmak
//     yerine ayrı, daha basit bir widget: PitchView'in tüm şekli düzenleme
//     (DragTarget/LongPressDraggable) etrafında kurulu, bu bir maç
//     çalışırken geçerli değil.
import 'package:flutter/material.dart';

import 'package:tactic_master/core/widgets/pitch_background_painter.dart';
import 'package:tactic_master/core/widgets/player_card.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';

class MatchPitchPlayers extends StatelessWidget {
  const MatchPitchPlayers({
    super.key,
    required this.lineup,
    required this.playersById,
    required this.onPlayerTap,
  });

  final Lineup lineup;
  final Map<String, Player> playersById;
  final ValueChanged<Player> onPlayerTap;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 0.85,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          return CustomPaint(
            painter: const PitchBackgroundPainter(),
            child: Stack(
              children: [
                for (final slot in lineup.formation.slots)
                  if (playersById[lineup.playerIdAt(slot.id)] case final player?)
                    Positioned(
                      left: slot.x * width - 30,
                      top: slot.y * height - 30,
                      width: 60,
                      child: PlayerCard(
                        player: player,
                        size: 40,
                        nameColor: Colors.white,
                        onTap: () => onPlayerTap(player),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
