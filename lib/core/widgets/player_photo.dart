// EN: Deterministic player photo assignment (project doc, Faz 10 user
//     feedback — "her oyuncuya otomatik fotoğraf ata"). No Firestore schema
//     change: a player's photo is derived purely from their id (a stable
//     hash into a fixed-size pool), so any of the 150-200 photos the project
//     owner adds to assets/images/players/ (see that folder's README for the
//     naming convention) shows up automatically for existing AND future
//     players alike. Renders a Facebook-style empty-profile silhouette
//     placeholder — never a broken-image icon — whenever [playerPhotoCount]
//     is still 0 (no photos added yet) or the asset for a computed index is
//     missing.
// TR: Deterministik oyuncu fotoğrafı ataması (proje dokümanı, Faz 10
//     kullanıcı geri bildirimi — "her oyuncuya otomatik fotoğraf ata").
//     Firestore şema değişikliği yok: bir oyuncunun fotoğrafı tamamen
//     id'sinden türetilir (sabit boyutlu bir havuza kararlı bir hash), bu
//     yüzden proje sahibinin assets/images/players/'a ekleyeceği 150-200
//     fotoğraftan herhangi biri (adlandırma kuralı için o klasörün
//     README'sine bakın) hem mevcut hem gelecekteki oyuncular için otomatik
//     olarak görünür. [playerPhotoCount] hâlâ 0'ken (henüz fotoğraf
//     eklenmemiş) ya da hesaplanan bir indeks için asset bulunamadığında —
//     asla kırık-görsel ikonu değil — Facebook tarzı boş profil silüeti
//     placeholder'ı gösterir.
import 'package:flutter/material.dart';

/// EN: Update this to the exact number of photos you add to
/// assets/images/players/ (named player_001 through player_{N}).
/// TR: assets/images/players/'a eklediğiniz gerçek fotoğraf sayısına
/// (player_001'den player_{N}'e kadar adlandırılmış) güncelleyin.
const playerPhotoCount = 0;

String? playerPhotoAssetPath(String playerId) {
  if (playerPhotoCount <= 0) return null;
  final index = (playerId.hashCode.abs() % playerPhotoCount) + 1;
  return 'assets/images/players/player_${index.toString().padLeft(3, '0')}.png';
}

/// EN: Renders the player's photo (or the empty-profile placeholder) as a
/// perfect circle filling its box — callers size it via a parent SizedBox.
/// TR: Oyuncunun fotoğrafını (ya da boş profil placeholder'ını) kutusunu
/// dolduran mükemmel bir daire olarak render eder — çağıranlar üst bir
/// SizedBox ile boyutlandırır.
class PlayerAvatarImage extends StatelessWidget {
  const PlayerAvatarImage({super.key, required this.playerId});

  final String playerId;

  @override
  Widget build(BuildContext context) {
    final assetPath = playerPhotoAssetPath(playerId);
    return ClipOval(
      child: assetPath == null
          ? const _EmptyProfilePlaceholder()
          : Image.asset(
              assetPath,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const _EmptyProfilePlaceholder(),
            ),
    );
  }
}

/// EN: A Facebook-style empty-profile silhouette: light grey circle with a
/// slightly darker grey person icon.
/// TR: Facebook tarzı boş profil silüeti: hafif gri daire, biraz daha koyu
/// gri bir kişi ikonu.
class _EmptyProfilePlaceholder extends StatelessWidget {
  const _EmptyProfilePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFD0D3D9),
      child: LayoutBuilder(
        builder: (context, constraints) => Icon(
          Icons.person,
          size: constraints.maxWidth * 0.75,
          color: const Color(0xFFA0A4AC),
        ),
      ),
    );
  }
}
