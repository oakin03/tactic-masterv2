// EN: Horizontal scrollable player list (project doc section 2.1), used for
//     both the Yedek (bench) and Rezerv (reserve) zones on the tactics
//     screen (Faz 10 — generalized from a bench-only widget so all three
//     zones — pitch slot, bench, reserve — share the same drag-and-drop
//     behavior). Also acts itself as a DragTarget: dropping any player's
//     card here moves them into this zone.
// TR: Yatay kaydırmalı oyuncu listesi (proje dokümanı bölüm 2.1), taktik
//     ekranındaki hem Yedek hem Rezerv bölgeleri için kullanılır (Faz 10 —
//     üç bölgenin de — saha slotu, yedek, rezerv — aynı sürükle-bırak
//     davranışını paylaşması için sadece-yedek bir widget'tan
//     genelleştirildi). Aynı zamanda kendisi bir DragTarget'tır: herhangi
//     bir oyuncu kartını buraya bırakmak onu bu bölgeye taşır.
import 'package:flutter/material.dart';

import '../../../../core/widgets/player_card.dart';
import '../../../../core/widgets/player_profile_sheet.dart';
import '../../../player/domain/models/player.dart';

class PlayerStrip extends StatelessWidget {
  const PlayerStrip({
    super.key,
    required this.players,
    required this.onDrop,
    this.emptyLabel,
  });

  final List<Player> players;

  /// EN: Called with the dropped player's id when a card from another zone
  /// is dragged onto this strip.
  /// TR: Başka bir bölgeden bir kart bu şeride sürüklendiğinde, bırakılan
  /// oyuncunun id'siyle çağrılır.
  final void Function(String playerId) onDrop;

  /// EN: Shown centered when [players] is empty; if null, an empty zone is
  /// just a blank drop target (matching the original bench behavior).
  /// TR: [players] boşken ortalanmış gösterilir; null ise boş bir bölge
  /// sadece boş bir bırakma hedefidir (orijinal yedek davranışıyla aynı).
  final String? emptyLabel;

  @override
  Widget build(BuildContext context) {
    return DragTarget<String>(
      onWillAcceptWithDetails: (details) => true,
      onAcceptWithDetails: (details) => onDrop(details.data),
      builder: (context, candidateData, rejectedData) {
        final isHovering = candidateData.isNotEmpty;

        return Container(
          height: 96,
          color: isHovering
              ? Theme.of(context).colorScheme.primaryContainer
              : Colors.transparent,
          child: players.isEmpty
              ? (emptyLabel == null
                  ? const SizedBox.shrink()
                  : Center(
                      child: Text(
                        emptyLabel!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ))
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  itemCount: players.length,
                  itemBuilder: (context, index) {
                    final player = players[index];
                    final card = PlayerCard(
                      player: player,
                      size: 48,
                      onTap: () => showPlayerProfileSheet(context, player),
                    );

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      // EN: LongPressDraggable — see the identical note in
                      //     PitchView; here it keeps a plain horizontal
                      //     swipe free to scroll the strip itself.
                      // TR: LongPressDraggable — PitchView'deki aynı nota
                      //     bakın; burada düz bir yatay kaydırmayı şeridin
                      //     kendisini kaydırmak için serbest bırakır.
                      child: LongPressDraggable<String>(
                        data: player.id,
                        feedback: Opacity(opacity: 0.8, child: card),
                        childWhenDragging: Opacity(opacity: 0.3, child: card),
                        child: card,
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
