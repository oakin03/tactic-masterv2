// EN: Loads a bundled asset as a raw dart:ui Image — the primitive
//     CustomPainter-based compositing needs (canvas.drawImage/
//     drawImageRect) that the `Image` widget alone doesn't expose. Used by
//     the club identity feature's crest/kit composite painters (lib/
//     features/club_identity/presentation/widgets/), which layer several
//     user-supplied silhouette PNGs (shape, pattern) with independent
//     colors and need real Canvas access to mask one layer by another's
//     alpha — something a plain widget tree can't do.
// TR: Bir bundled asset'i ham bir dart:ui Image olarak yükler —
//     CustomPainter tabanlı kompozisyonun (canvas.drawImage/
//     drawImageRect) ihtiyaç duyduğu, sadece `Image` widget'ının
//     sağlamadığı ilkel. Kulüp kimliği özelliğinin amblem/forma kompozit
//     çizicileri (lib/features/club_identity/presentation/widgets/)
//     tarafından kullanılır; bunlar kullanıcının sağladığı birkaç silüet
//     PNG'sini (şekil, desen) bağımsız renklerle katmanlar ve bir katmanı
//     diğerinin alfasıyla maskelemek için gerçek Canvas erişimine ihtiyaç
//     duyar — düz bir widget ağacının yapamayacağı bir şey.
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;

Future<ui.Image> loadUiImage(String assetPath) async {
  final data = await rootBundle.load(assetPath);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  final frame = await codec.getNextFrame();
  return frame.image;
}
