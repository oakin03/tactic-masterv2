// EN: Shared minute-by-minute match event list (project doc sections 3's
//     live ticker and 5.2's "Genel Bakış" fixture detail tab — goals and
//     cards, newest first). Used by both the live match's Saha tab and the
//     fixture detail screen (Phase 6), so the two present events identically.
// TR: Paylaşılan dakika dakika maç olay listesi (proje dokümanı bölüm 3'ün
//     canlı akışı ve bölüm 5.2'nin "Genel Bakış" fikstür detay sekmesi —
//     goller ve kartlar, en yeni en üstte). Hem canlı maçın Saha sekmesinde
//     hem fikstür detay ekranında (Faz 6) kullanılır, böylece ikisi olayları
//     birebir aynı şekilde sunar.
import 'package:flutter/material.dart';

import '../../domain/models/match_event.dart';

class MatchEventList extends StatelessWidget {
  const MatchEventList({
    super.key,
    required this.events,
    required this.homeName,
    required this.awayName,
    this.emptyPlaceholder,
  });

  final List<MatchEvent> events;
  final String homeName;
  final String awayName;
  final Widget? emptyPlaceholder;

  @override
  Widget build(BuildContext context) {
    final sortedEvents = [...events]..sort((a, b) => b.minute.compareTo(a.minute));

    if (sortedEvents.isEmpty) {
      return emptyPlaceholder ?? const SizedBox.shrink();
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: sortedEvents.length,
      itemBuilder: (context, index) {
        final event = sortedEvents[index];
        return ListTile(
          dense: true,
          leading: _EventIcon(type: event.type),
          title: Text("${event.minute}' ${event.playerName}"), // localization-ok: dynamic data
          trailing: Text(
            event.side == MatchSide.home ? homeName : awayName,
            overflow: TextOverflow.ellipsis,
          ),
        );
      },
    );
  }
}

class _EventIcon extends StatelessWidget {
  const _EventIcon({required this.type});

  final MatchEventType type;

  @override
  Widget build(BuildContext context) {
    return switch (type) {
      MatchEventType.goal => const Icon(Icons.sports_soccer),
      MatchEventType.yellowCard => const Icon(Icons.square, color: Color(0xFFF1C40F)),
      MatchEventType.redCard => const Icon(Icons.square, color: Color(0xFFE74C3C)),
    };
  }
}
