// EN: Renders a full ClubKit via KitPainter, sized as a jersey (slightly
//     wider than tall to fit the sleeves) rather than a square. Loads the
//     pattern image asynchronously (see ClubCrestWidget's header for why)
//     — the jersey silhouette itself needs no asset (still procedurally
//     drawn, see jersey_shape.dart), so this widget never shows a
//     placeholder the way ClubCrestWidget can: a missing/not-yet-added
//     pattern asset just renders as a solid-color jersey.
// TR: KitPainter ile tam bir ClubKit'i render eder, kare yerine forma
//     boyutunda (kolların sığması için biraz enli) boyutlandırılır. Desen
//     görselini asenkron yükler (nedeni için ClubCrestWidget'ın başlığına
//     bakın) — forma silüetinin kendisi hiç asset gerektirmez (hâlâ
//     prosedürel çizilir, bkz. jersey_shape.dart), bu yüzden bu widget
//     ClubCrestWidget'ın yapabildiği gibi hiçbir zaman bir placeholder
//     göstermez: eksik/henüz eklenmemiş bir desen asset'i sadece düz
//     renkli bir forma olarak render edilir.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:tactic_master/core/utils/load_ui_image.dart';

import '../../domain/models/club_kit.dart';
import 'kit_painter.dart';

class ClubKitWidget extends StatefulWidget {
  const ClubKitWidget({super.key, required this.kit, this.width = 72});

  final ClubKit kit;
  final double width;

  @override
  State<ClubKitWidget> createState() => _ClubKitWidgetState();
}

class _ClubKitWidgetState extends State<ClubKitWidget> {
  ui.Image? _patternImage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ClubKitWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kit.pattern != widget.kit.pattern) {
      _patternImage = null;
      _load();
    }
  }

  Future<void> _load() async {
    final patternPath = widget.kit.pattern.assetPath;
    if (patternPath == null) {
      setState(() => _patternImage = null);
      return;
    }
    ui.Image? patternImage;
    try {
      patternImage = await loadUiImage(patternPath);
    } catch (_) {
      // EN/TR: No asset yet — renders as a solid-color jersey instead.
    }
    if (!mounted) return;
    setState(() => _patternImage = patternImage);
  }

  @override
  Widget build(BuildContext context) {
    final height = widget.width * 0.9;
    return CustomPaint(
      size: Size(widget.width, height),
      painter: KitPainter(patternImage: _patternImage, color1: widget.kit.color1, color2: widget.kit.color2),
    );
  }
}
