// EN: One kit's (forma — home or away) choices: pattern + 2 colors. Home
//     and away are two independent ClubKit instances (project doc:
//     "ikisi de ayrı seçilsin") — nothing here ties them together.
// TR: Bir formanın (ev sahibi ya da deplasman) seçimleri: desen + 2 renk.
//     Ev sahibi ve deplasman iki bağımsız ClubKit örneğidir (proje
//     dokümanı: "ikisi de ayrı seçilsin") — burada ikisini birbirine
//     bağlayan hiçbir şey yok.
import 'package:flutter/material.dart';

import 'kit_pattern.dart';

class ClubKit {
  const ClubKit({
    required this.pattern,
    required this.color1,
    required this.color2,
  });

  factory ClubKit.initialHome() => const ClubKit(
        pattern: KitPattern.plain,
        color1: Color(0xFF1E4FD6),
        color2: Color(0xFFFFFFFF),
      );

  factory ClubKit.initialAway() => const ClubKit(
        pattern: KitPattern.plain,
        color1: Color(0xFFFFFFFF),
        color2: Color(0xFF1E4FD6),
      );

  factory ClubKit.fromFirestore(Map<String, dynamic> data) {
    return ClubKit(
      pattern: KitPattern.fromCode(data['patternId'] as String),
      color1: Color(data['color1'] as int),
      color2: Color(data['color2'] as int),
    );
  }

  final KitPattern pattern;
  final Color color1;
  final Color color2;

  ClubKit copyWith({KitPattern? pattern, Color? color1, Color? color2}) {
    return ClubKit(
      pattern: pattern ?? this.pattern,
      color1: color1 ?? this.color1,
      color2: color2 ?? this.color2,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'patternId': pattern.code,
        'color1': color1.toARGB32(),
        'color2': color2.toARGB32(),
      };
}
