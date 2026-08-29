// EN: Paints a kit's jersey silhouette (filled with color1, still
//     procedurally drawn — see jersey_shape.dart's header for why only the
//     pattern layer, not the jersey outline itself, became user-supplied
//     art) and the pattern overlay (a user-supplied silhouette image,
//     tinted color2, clipped to the jersey). Clipping an image to a
//     *Path* (the jersey) is simpler than the crest's shape+pattern case
//     (two independent images) — no saveLayer/srcIn masking needed, a
//     plain `canvas.clipPath` suffices since the jersey outline is still a
//     real Path.
// TR: Bir formanın forma silüetini (color1 ile dolu, hâlâ prosedürel
//     çizilir — sadece desen katmanının, forma ana hattının kendisinin
//     değil, neden kullanıcı tarafından sağlanan sanata döndüğü için
//     jersey_shape.dart'ın başlığına bakın) ve desen katmanını (kullanıcı
//     tarafından sağlanan bir silüet görseli, color2 ile renklendirilmiş,
//     formaya kırpılmış) çizer. Bir görseli bir *Path*'e (forma) kırpmak,
//     amblemin şekil+desen durumundan (iki bağımsız görsel) daha basit —
//     forma ana hattı hâlâ gerçek bir Path olduğu için saveLayer/srcIn
//     maskelemesine gerek yok, düz bir `canvas.clipPath` yeterli.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/models/jersey_shape.dart';

class KitPainter extends CustomPainter {
  const KitPainter({
    required this.patternImage,
    required this.color1,
    required this.color2,
  });

  final ui.Image? patternImage;
  final Color color1;
  final Color color2;

  @override
  void paint(Canvas canvas, Size size) {
    final jerseyPath = buildJerseySilhouette(size);
    canvas.drawPath(jerseyPath, Paint()..color = color1);

    final pattern = patternImage;
    if (pattern != null) {
      canvas.save();
      canvas.clipPath(jerseyPath);
      canvas.drawImageRect(
        pattern,
        Rect.fromLTWH(0, 0, pattern.width.toDouble(), pattern.height.toDouble()),
        Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..colorFilter = ColorFilter.mode(color2, BlendMode.srcIn),
      );
      canvas.restore();
    }

    canvas.drawPath(
      jerseyPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.015,
    );
  }

  @override
  bool shouldRepaint(covariant KitPainter oldDelegate) =>
      patternImage != oldDelegate.patternImage || color1 != oldDelegate.color1 || color2 != oldDelegate.color2;
}
