// EN: Renders a full ClubCrest — a LogoDesign's base+detail pair composited
//     via CrestCompositePainter. Loads the base/detail images asynchronously
//     (see load_ui_image.dart for why a CustomPainter needs raw ui.Image
//     rather than the `Image` widget) and shows a simple placeholder badge
//     whenever the base asset hasn't been added yet — same "still buildable
//     before assets exist" resilience as player_photo.dart's
//     PlayerAvatarImage. Used identically for the player's own crest and any
//     rival's (crestForRivalName's output is just another ClubCrest), and
//     also reused as the tile preview inside the design picker on the setup
//     screen (a small ClubCrestWidget with the currently-chosen colors).
// TR: Tam bir ClubCrest'i render eder — bir LogoDesign'ın base+detail
//     çiftini CrestCompositePainter ile kompoze eder. base/detail
//     görsellerini asenkron yükler (bir CustomPainter'ın neden `Image`
//     widget'ı yerine ham ui.Image'a ihtiyaç duyduğu için bkz.
//     load_ui_image.dart) ve base asset'i henüz eklenmediyse basit bir
//     placeholder rozeti gösterir — player_photo.dart'ın PlayerAvatarImage'ı
//     ile aynı "asset'ler var olmadan önce de inşa edilebilir kalma"
//     dayanıklılığı. Oyuncunun kendi amblemi için de herhangi bir rakibinki
//     için de (crestForRivalName'in çıktısı sadece başka bir ClubCrest'tir)
//     birebir aynı şekilde kullanılır, ayrıca kurulum ekranındaki tasarım
//     seçicisinin içinde kart önizlemesi olarak da (o an seçili renklerle
//     küçük bir ClubCrestWidget) tekrar kullanılır.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/utils/load_ui_image.dart';

import '../../domain/models/club_crest.dart';
import 'crest_composite_painter.dart';

class ClubCrestWidget extends StatefulWidget {
  const ClubCrestWidget({super.key, required this.crest, this.size = 64});

  final ClubCrest crest;
  final double size;

  @override
  State<ClubCrestWidget> createState() => _ClubCrestWidgetState();
}

class _ClubCrestWidgetState extends State<ClubCrestWidget> {
  ui.Image? _baseImage;
  ui.Image? _detailImage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ClubCrestWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.crest.design != widget.crest.design) {
      _baseImage = null;
      _detailImage = null;
      _load();
    }
  }

  Future<void> _load() async {
    final crest = widget.crest;
    ui.Image? baseImage;
    try {
      baseImage = await loadUiImage(crest.design.basePath);
    } catch (_) {
      // EN/TR: No asset yet — placeholder is shown instead, see build().
    }

    ui.Image? detailImage;
    try {
      detailImage = await loadUiImage(crest.design.detailPath);
    } catch (_) {
      // EN/TR: Detail is best-effort — a missing detail asset just means
      // the crest renders as a solid base silhouette.
    }

    if (!mounted) return;
    setState(() {
      _baseImage = baseImage;
      _detailImage = detailImage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final baseImage = _baseImage;

    if (baseImage == null) {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: AppColors.surfaceElevated, shape: BoxShape.circle),
        child: Icon(Icons.shield, size: size * 0.6, color: AppColors.textSecondary),
      );
    }

    return CustomPaint(
      size: Size(size, size),
      painter: CrestCompositePainter(
        baseImage: baseImage,
        detailImage: _detailImage,
        color1: widget.crest.color1,
        color2: widget.crest.color2,
      ),
    );
  }
}
