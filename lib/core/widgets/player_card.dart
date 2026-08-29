// EN: Shared player card widget (project doc section 2.2, redesigned Faz 10
//     per user feedback): a round player photo (see player_photo.dart) with
//     the name below it, a round position badge on the top left and a round
//     rating badge on the top right — same size, same vertical alignment,
//     bold text in both — and an optional red down-arrow overlay when the
//     player is in the wrong position. Used on both the tactics screen and
//     (Faz 12) the in-match pitch. [nameColor] defaults to the ambient text
//     color for light backgrounds (bench/reserve strips) but callers on a
//     green pitch pass [Colors.white] so the name stays legible.
// TR: Paylaşılan oyuncu kartı widget'ı (proje dokümanı bölüm 2.2, Faz 10'da
//     kullanıcı geri bildirimine göre yeniden tasarlandı): altında ismin
//     olduğu yuvarlak bir oyuncu fotoğrafı (bkz. player_photo.dart), sol
//     üstte yuvarlak bir mevki rozeti ve sağ üstte yuvarlak bir rating
//     rozeti — ikisi de aynı boyut, aynı dikey hizada, ikisinde de kalın
//     yazı — ve oyuncu yanlış pozisyondaysa isteğe bağlı kırmızı aşağı ok
//     overlay'i. Hem taktik ekranında hem (Faz 12) maç içi sahada
//     kullanılır. [nameColor], açık arka planlar (yedek/rezerv şeritleri)
//     için ortam metin rengine varsayılan olur, ama yeşil saha üzerindeki
//     çağıranlar ismin okunaklı kalması için [Colors.white] verir.
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../features/player/domain/models/player.dart';
import 'player_photo.dart';

class PlayerCard extends StatelessWidget {
  const PlayerCard({
    super.key,
    required this.player,
    this.size = 64,
    this.showWrongPositionWarning = false,
    this.highlighted = false,
    this.nameColor,
    this.onTap,
  });

  final Player player;
  final double size;
  final bool showWrongPositionWarning;
  final bool highlighted;
  final Color? nameColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final badgeSize = size * 0.46;

    final card = SizedBox(
      width: size + 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size + 12,
            height: size + 12,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 6,
                  top: 6,
                  child: Container(
                    width: size,
                    height: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: highlighted ? Border.all(color: AppColors.primary, width: 2) : null,
                    ),
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: PlayerAvatarImage(playerId: player.id),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  child: _RoundBadge(
                    label: player.position.code,
                    size: badgeSize,
                    background: AppColors.primary,
                    foreground: Colors.white,
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: _RoundBadge(
                    label: '${player.overallRating}', // localization-ok: a plain number, not user-facing text
                    size: badgeSize,
                    background: Colors.white,
                    foreground: Colors.black87,
                  ),
                ),
                if (showWrongPositionWarning)
                  Positioned(
                    left: 0,
                    right: 0,
                    top: -4,
                    child: Center(
                      child: Icon(
                        Icons.arrow_downward,
                        color: AppColors.warning,
                        size: size * 0.3,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            player.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: size * 0.18,
              color: nameColor,
              fontWeight: nameColor != null ? FontWeight.w600 : null,
              // EN: A dark shadow keeps a light [nameColor] (white, on the
              //     pitch's textured green) readable regardless of what's
              //     directly behind the tiny name text — without it, white
              //     text on the pitch background painter's grass stripes
              //     reads as washed-out/grey at this font size.
              // TR: Koyu bir gölge, açık bir [nameColor]'ın (sahanın
              //     desenli yeşilinde beyaz) küçük isim metninin tam
              //     arkasında ne olursa olsun okunaklı kalmasını sağlar —
              //     olmadan, saha arka plan çizicisinin çim çizgileri
              //     üzerindeki beyaz metin bu font boyutunda solgun/gri
              //     görünür.
              shadows: nameColor != null
                  ? const [Shadow(color: Colors.black54, blurRadius: 3)]
                  : null,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return card;
    return GestureDetector(onTap: onTap, child: card);
  }
}

class _RoundBadge extends StatelessWidget {
  const _RoundBadge({
    required this.label,
    required this.size,
    required this.background,
    required this.foreground,
  });

  final String label;
  final double size;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 2)],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: size * 0.4,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
