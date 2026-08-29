// EN: Composites a crest's base layer (tinted color1) and detail layer
//     (tinted color2, masked to the base's own alpha) — both are
//     user-supplied silhouette images forming one LogoDesign pair (see
//     logo_design.dart's header), so masking one onto the other needs real
//     Canvas access: `saveLayer` isolates the composite, the base is drawn
//     first (becoming the layer's alpha "destination"), then the detail is
//     drawn with `BlendMode.srcIn` so it only shows where the base already
//     has coverage — the standard Skia technique for masking an arbitrary
//     image by another arbitrary image's silhouette.
// TR: Bir amblemin base katmanını (color1 ile renklendirilmiş) ve detail
//     katmanını (color2 ile renklendirilmiş, base'in kendi alfasına
//     maskelenmiş) kompoze eder — ikisi de kullanıcının sağladığı, tek bir
//     LogoDesign çifti oluşturan silüet görselleri (bkz. logo_design.dart'ın
//     başlığı), bu yüzden birini diğerine maskelemek gerçek Canvas erişimi
//     gerektiriyor: `saveLayer` kompoziti izole eder, base önce çizilir
//     (katmanın alfa "hedefi" haline gelir), sonra detail `BlendMode.srcIn`
//     ile çizilir, böylece sadece base'in zaten kapsadığı yerde görünür —
//     rastgele bir görseli başka rastgele bir görselin silüetiyle
//     maskelemenin standart Skia tekniği.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

class CrestCompositePainter extends CustomPainter {
  const CrestCompositePainter({
    required this.baseImage,
    required this.detailImage,
    required this.color1,
    required this.color2,
  });

  final ui.Image baseImage;
  final ui.Image? detailImage;
  final Color color1;
  final Color color2;

  @override
  void paint(Canvas canvas, Size size) {
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);

    canvas.saveLayer(dst, Paint());
    canvas.drawImageRect(
      baseImage,
      Rect.fromLTWH(0, 0, baseImage.width.toDouble(), baseImage.height.toDouble()),
      dst,
      Paint()..colorFilter = ColorFilter.mode(color1, BlendMode.srcIn),
    );

    final detail = detailImage;
    if (detail != null) {
      canvas.drawImageRect(
        detail,
        Rect.fromLTWH(0, 0, detail.width.toDouble(), detail.height.toDouble()),
        dst,
        Paint()
          ..colorFilter = ColorFilter.mode(color2, BlendMode.srcIn)
          ..blendMode = BlendMode.srcIn,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CrestCompositePainter oldDelegate) =>
      baseImage != oldDelegate.baseImage ||
      detailImage != oldDelegate.detailImage ||
      color1 != oldDelegate.color1 ||
      color2 != oldDelegate.color2;
}
