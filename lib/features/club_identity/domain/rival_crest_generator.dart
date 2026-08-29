// EN: Generates a rival club's crest deterministically from its name —
//     never stored in Firestore, mirroring player_photo.dart's
//     `player.id.hashCode.abs() % playerPhotoCount` approach exactly: the
//     same rival name always produces the same crest, computed on the fly
//     wherever it's displayed (standings table, fixtures list). This is
//     what makes "diğer takımların da random logoları üretilmesi
//     gerekiyor" true without any schema change to LeagueSeason or a
//     season-generation-time write.
// TR: Bir rakip kulübün amblemini adından deterministik olarak üretir —
//     asla Firestore'a kaydedilmez, player_photo.dart'ın
//     `player.id.hashCode.abs() % playerPhotoCount` yaklaşımını birebir
//     yansıtır: aynı rakip adı her zaman aynı amblemi üretir, gösterildiği
//     her yerde (puan durumu tablosu, fikstür listesi) anlık hesaplanır.
//     "Diğer takımların da random logoları üretilmesi gerekiyor"u,
//     LeagueSeason'a hiçbir şema değişikliği ya da sezon-üretim-zamanı
//     yazması olmadan doğru kılan şey budur.
import 'dart:math';

import 'club_color_palette.dart';
import 'models/club_crest.dart';
import 'models/logo_design.dart';

ClubCrest crestForRivalName(String clubName) {
  final random = Random(clubName.hashCode);

  final colors = [...clubColorPalette]..shuffle(random);

  return ClubCrest(
    design: LogoDesign.values[random.nextInt(LogoDesign.values.length)],
    color1: colors[0],
    color2: colors[1],
  );
}
