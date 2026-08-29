// EN: A club crest's choices: one LogoDesign (a matched base+detail pair,
//     see logo_design.dart) plus 2 colors. color1 tints the design's base
//     layer, color2 tints its detail layer — see club_crest_widget.dart for
//     how these composite. Deliberately just 2 layers/2 colors, not a
//     shape+pattern+icon+3-colors mix (project owner: "ortaya ekstra bişey
//     eklenmeyecek" — no separate center icon on top of the design).
// TR: Bir kulüp amblemi seçimi: bir LogoDesign (eşleşen bir base+detail
//     çifti, bkz. logo_design.dart) artı 2 renk. color1 tasarımın base
//     katmanını, color2 detail katmanını renklendirir — bunların nasıl
//     kompoze edildiği için bkz. club_crest_widget.dart. Bilerek sadece 2
//     katman/2 renk, şekil+desen+simge+3-renk karışımı değil (proje sahibi:
//     "ortaya ekstra bişey eklenmeyecek" — tasarımın üzerine ayrı bir
//     merkez simge eklenmiyor).
import 'package:flutter/material.dart';

import 'logo_design.dart';

class ClubCrest {
  const ClubCrest({
    required this.design,
    required this.color1,
    required this.color2,
  });

  /// EN: A reasonable non-null default so a fresh setup screen has
  /// something to preview before the user picks anything.
  /// TR: Kullanıcı henüz bir şey seçmeden önce taze bir kurulum ekranının
  /// önizleyecek bir şeyi olması için makul, null olmayan bir varsayılan.
  factory ClubCrest.initial() => const ClubCrest(
        design: LogoDesign.logo01,
        color1: Color(0xFF1E4FD6),
        color2: Color(0xFFFFFFFF),
      );

  factory ClubCrest.fromFirestore(Map<String, dynamic> data) {
    return ClubCrest(
      design: LogoDesign.fromCode(data['designId'] as String),
      color1: Color(data['color1'] as int),
      color2: Color(data['color2'] as int),
    );
  }

  final LogoDesign design;
  final Color color1;
  final Color color2;

  ClubCrest copyWith({
    LogoDesign? design,
    Color? color1,
    Color? color2,
  }) {
    return ClubCrest(
      design: design ?? this.design,
      color1: color1 ?? this.color1,
      color2: color2 ?? this.color2,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'designId': design.code,
        'color1': color1.toARGB32(),
        'color2': color2.toARGB32(),
      };
}
