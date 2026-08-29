// EN: The "Kondisyon" tab of the live match screen (project doc section
//     3.1): home team listed on the left with the condition bar to the
//     right of each name, away team on the right with the bar to the left
//     of each name (a mirrored layout). Condition values come from the
//     placeholder condition_calculator, driven by the match's current
//     minute.
// TR: Canlı maç ekranının "Kondisyon" sekmesi (proje dokümanı bölüm 3.1):
//     ev sahibi takım solda, kondisyon barı her ismin sağında; deplasman
//     takımı sağda, bar her ismin solunda (ayna düzen) listelenir.
//     Kondisyon değerleri, maçın mevcut dakikasına göre çalışan yer tutucu
//     condition_calculator'dan gelir.
import 'package:flutter/material.dart';

import 'package:tactic_master/core/widgets/condition_bar.dart';
import 'package:tactic_master/features/match/domain/condition_calculator.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';

class ConditionTabView extends StatelessWidget {
  const ConditionTabView({
    super.key,
    required this.homeSquad,
    required this.awaySquad,
    required this.currentMinute,
  });

  final List<Player> homeSquad;
  final List<Player> awaySquad;
  final int currentMinute;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _TeamConditionList(squad: homeSquad, currentMinute: currentMinute, mirrored: false)),
        const VerticalDivider(width: 1),
        Expanded(child: _TeamConditionList(squad: awaySquad, currentMinute: currentMinute, mirrored: true)),
      ],
    );
  }
}

class _TeamConditionList extends StatelessWidget {
  const _TeamConditionList({
    required this.squad,
    required this.currentMinute,
    required this.mirrored,
  });

  final List<Player> squad;
  final int currentMinute;

  /// EN: True for the away column — bar sits to the left of the name.
  /// TR: Deplasman sütunu için true — bar ismin solunda durur.
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      itemCount: squad.length,
      itemBuilder: (context, index) {
        final player = squad[index];
        final condition = conditionAt(
          minute: currentMinute,
          age: player.age,
          stamina: player.stamina,
        );

        final nameText = Expanded(
          child: Text(
            player.name,
            overflow: TextOverflow.ellipsis,
            textAlign: mirrored ? TextAlign.right : TextAlign.left,
          ),
        );
        final bar = ConditionBar(value: condition);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: mirrored
                ? [bar, const SizedBox(width: 8), nameText]
                : [nameText, const SizedBox(width: 8), bar],
          ),
        );
      },
    );
  }
}
