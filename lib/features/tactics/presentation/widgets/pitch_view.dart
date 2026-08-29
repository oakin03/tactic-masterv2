// EN: Vertical pitch visualization for the tactics screen (project doc
//     section 2.1): draws the pitch markings via CustomPainter, then
//     positions a PlayerCard (or an empty-slot placeholder) at each
//     formation slot's fractional coordinate. Every slot is a DragTarget
//     accepting a dragged player id from another slot or the bench, and
//     every occupied slot's card is itself Draggable.
// TR: Taktik ekranı için dikey saha görselleştirmesi (proje dokümanı bölüm
//     2.1): saha çizgilerini CustomPainter ile çizer, ardından her formasyon
//     slotunun kesirli koordinatına bir PlayerCard (veya boş slot yer
//     tutucusu) yerleştirir. Her slot, başka bir slottan veya yedek
//     listesinden sürüklenen bir oyuncu id'sini kabul eden bir DragTarget'tır
//     ve dolu her slotun kartı kendisi de Draggable'dır.
import 'package:flutter/material.dart';

import '../../../../core/widgets/pitch_background_painter.dart';
import '../../../../core/widgets/player_card.dart';
import '../../../../core/widgets/player_profile_sheet.dart';
import '../../../player/domain/models/player.dart';
import '../../domain/models/lineup.dart';

class PitchView extends StatelessWidget {
  const PitchView({
    super.key,
    required this.lineup,
    required this.playersById,
    required this.onSlotDrop,
  });

  final Lineup lineup;
  final Map<String, Player> playersById;

  /// EN: Called with (draggedPlayerId, targetSlotId) when a player is
  /// dropped onto a slot.
  /// TR: Bir oyuncu bir slota bırakıldığında (sürüklenenOyuncuId,
  /// hedefSlotId) ile çağrılır.
  final void Function(String playerId, String slotId) onSlotDrop;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      // EN: Faz 10 — shrunk from 0.68 (tall) so the whole tactics screen
      //     (formation picker + pitch + bench + reserve) fits one screen
      //     without scrolling.
      // TR: Faz 10 — tüm taktik ekranının (formasyon seçici + saha + yedek
      //     + rezerv) scroll olmadan tek ekrana sığması için 0.68'den
      //     (uzun) küçültüldü.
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
                  Positioned(
                    left: slot.x * width - 30,
                    top: slot.y * height - 30,
                    width: 60,
                    child: DragTarget<String>(
                      onWillAcceptWithDetails: (details) => true,
                      onAcceptWithDetails: (details) =>
                          onSlotDrop(details.data, slot.id),
                      builder: (context, candidateData, rejectedData) {
                        final playerId = lineup.playerIdAt(slot.id);
                        final player =
                            playerId != null ? playersById[playerId] : null;
                        final isHovering = candidateData.isNotEmpty;

                        if (player == null) {
                          return _EmptySlot(
                            positionCode: slot.position.code,
                            highlighted: isHovering,
                          );
                        }

                        final card = PlayerCard(
                          player: player,
                          size: 40,
                          highlighted: isHovering,
                          nameColor: Colors.white,
                          showWrongPositionWarning:
                              player.position != slot.position,
                          onTap: () => showPlayerProfileSheet(context, player),
                        );

                        // EN: LongPressDraggable rather than Draggable — a
                        //     plain (omnidirectional) Draggable steals
                        //     vertical drag gestures from the screen's
                        //     scroll view, making the bench/auto-sub
                        //     controls below the pitch unreachable.
                        // TR: Draggable yerine LongPressDraggable — düz
                        //     (her yöne tepki veren) bir Draggable, ekranın
                        //     kaydırma view'ından dikey sürükleme
                        //     hareketlerini çalar ve sahanın altındaki
                        //     yedek/oto-değişim kontrollerini
                        //     erişilemez hale getirir.
                        return LongPressDraggable<String>(
                          data: player.id,
                          feedback: Opacity(opacity: 0.8, child: card),
                          childWhenDragging: Opacity(opacity: 0.3, child: card),
                          child: card,
                        );
                      },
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

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.positionCode, required this.highlighted});

  final String positionCode;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: highlighted ? 0.5 : 0.25),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Center(
            child: Text(
              positionCode,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
