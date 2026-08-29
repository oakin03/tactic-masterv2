// EN: Shared CustomPainter drawing a simplified vertical football pitch
//     (touchlines, halfway line, center circle, both penalty boxes). Used by
//     both the tactics screen's formation editor and the live match pitch
//     tab, so the two visually match.
// TR: Sadeleştirilmiş dikey bir futbol sahası (taç çizgileri, orta saha
//     çizgisi, orta yuvarlak, her iki ceza sahası) çizen paylaşılan
//     CustomPainter. Hem taktik ekranının formasyon düzenleyicisinde hem
//     canlı maç saha sekmesinde kullanılır, böylece ikisi görsel olarak
//     birbirini tutar.
import 'package:flutter/material.dart';

class PitchBackgroundPainter extends CustomPainter {
  const PitchBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF2E7D32));
    canvas.drawRect(
      Rect.fromLTWH(4, 4, size.width - 8, size.height - 8),
      linePaint,
    );
    canvas.drawLine(
      Offset(4, size.height / 2),
      Offset(size.width - 4, size.height / 2),
      linePaint,
    );
    canvas.drawCircle(
      Offset(size.width / 2, size.height / 2),
      size.width * 0.16,
      linePaint,
    );

    final boxWidth = size.width * 0.6;
    final boxHeight = size.height * 0.14;
    canvas.drawRect(
      Rect.fromLTWH((size.width - boxWidth) / 2, 4, boxWidth, boxHeight),
      linePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(
        (size.width - boxWidth) / 2,
        size.height - 4 - boxHeight,
        boxWidth,
        boxHeight,
      ),
      linePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
