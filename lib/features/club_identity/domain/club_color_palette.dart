// EN: The color palette a club crest/kit is built from — 24 distinct,
//     saturated colors picked to read well as flat fills on a small crest
//     or a kit silhouette (project doc, "20-25 renklik bir palet"). Kept
//     entirely separate from AppColors (lib/app/theme/app_colors.dart),
//     which is the app's own UI chrome theme, not club branding — a user
//     picking a "banking app blue" club color should be free to, even
//     though that's nowhere near AppColors.primary.
// TR: Bir kulüp amblemi/formasının inşa edildiği renk paleti — küçük bir
//     amblemde ya da forma silüetinde düz dolgu olarak iyi okunacak şekilde
//     seçilmiş 24 belirgin, doygun renk (proje dokümanı, "20-25 renklik bir
//     palet"). AppColors'tan (lib/app/theme/app_colors.dart) tamamen ayrı
//     tutulur — o, uygulamanın kendi UI teması, kulüp markalaşması değil —
//     "banka uygulaması mavisi" bir kulüp rengi seçen bir kullanıcı, bu
//     AppColors.primary'ye hiç yakın olmasa da özgür olmalı.
import 'package:flutter/material.dart';

const clubColorPalette = <Color>[
  Color(0xFFD32F2F), // red
  Color(0xFF7B1E1E), // maroon
  Color(0xFF1E4FD6), // royal blue
  Color(0xFF0D1B4C), // navy
  Color(0xFF29B6F6), // sky blue
  Color(0xFF80D8FF), // light blue
  Color(0xFF1E8E3E), // green
  Color(0xFF0B3D1F), // dark green
  Color(0xFFFDD835), // yellow
  Color(0xFFD4AF37), // gold
  Color(0xFFF57C00), // orange
  Color(0xFF7B1FA2), // purple
  Color(0xFFE91E8C), // pink
  Color(0xFF000000), // black
  Color(0xFFFFFFFF), // white
  Color(0xFF9E9E9E), // grey
  Color(0xFFC0C0C0), // silver
  Color(0xFF00796B), // teal
  Color(0xFF00E5FF), // cyan
  Color(0xFF6D4C2F), // brown
  Color(0xFFAEEA00), // lime
  Color(0xFF3949AB), // indigo
  Color(0xFFDC143C), // crimson
  Color(0xFF4B0082), // deep violet
];
