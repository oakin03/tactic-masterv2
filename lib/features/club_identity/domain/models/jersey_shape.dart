// EN: The shared jersey (forma) silhouette every KitPattern is clipped to
//     — a simple short-sleeve shirt outline (body + two sleeves + a V-neck
//     notch), drawn procedurally so no image asset is needed, same
//     reasoning as CrestShape. Kept as a standalone function (not a
//     KitPattern member) since every pattern shares this one silhouette —
//     only the pattern overlay inside it changes.
// TR: Her KitPattern'in kırpıldığı paylaşılan forma silüeti — basit bir
//     kısa kollu tişört ana hattı (gövde + iki kol + bir V yaka çentiği),
//     hiçbir görsel asset gerekmeden prosedürel olarak çizilir, CrestShape
//     ile aynı gerekçe. Bağımsız bir fonksiyon olarak tutulur (bir
//     KitPattern üyesi değil) çünkü her desen bu tek silüeti paylaşır —
//     sadece içindeki desen katmanı değişir.
import 'package:flutter/material.dart';

Path buildJerseySilhouette(Size size) {
  final w = size.width;
  final h = size.height;

  return Path()
    ..moveTo(w * 0.32, 0)
    ..lineTo(w * 0.12, h * 0.06)
    ..lineTo(0, h * 0.28)
    ..lineTo(w * 0.16, h * 0.4)
    ..lineTo(w * 0.22, h * 0.3)
    ..lineTo(w * 0.22, h)
    ..lineTo(w * 0.78, h)
    ..lineTo(w * 0.78, h * 0.3)
    ..lineTo(w * 0.84, h * 0.4)
    ..lineTo(w, h * 0.28)
    ..lineTo(w * 0.88, h * 0.06)
    ..lineTo(w * 0.68, 0)
    ..quadraticBezierTo(w * 0.5, h * 0.16, w * 0.32, 0)
    ..close();
}
