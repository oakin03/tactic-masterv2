// EN: A single player-pack card (project doc section 9) — shows the pack
//     size and its cost in whichever currency it's priced in, and calls
//     [onOpen] when tapped. Disabled (and dimmed) when the wallet can't
//     cover the cost, per the same wallet balance the shop screen already
//     watches. Deliberately compact (small icon, tight spacing, a
//     FittedBox around the price label) since this renders inside a
//     3-column grid cell — a naive full-size layout overflowed the cell
//     (visible as Flutter's yellow/black overflow banner) once real price
//     labels like "150 Kulüp Parası" were long enough to need shrinking.
// TR: Tek bir oyuncu paketi kartı (proje dokümanı bölüm 9) — paketin
//     adedini ve fiyatlandığı para birimindeki maliyetini gösterir,
//     dokunulduğunda [onOpen]'ı çağırır. Cüzdan maliyeti karşılayamıyorsa
//     devre dışı (ve soluk) görünür, mağaza ekranının zaten izlediği aynı
//     cüzdan bakiyesine göre. Bilerek kompakt (küçük ikon, sıkı boşluk,
//     fiyat etiketinin etrafında bir FittedBox) çünkü bu, 3 sütunlu bir
//     grid hücresinin içinde render olur — "150 Kulüp Parası" gibi gerçek
//     fiyat etiketleri küçültme gerektirecek kadar uzun olunca, saf/tam
//     boyutlu bir layout hücreyi taşırdı (Flutter'ın sarı/siyah taşma
//     bandı olarak görünür).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/models/pack_offer.dart';

class PackCard extends StatelessWidget {
  const PackCard({
    super.key,
    required this.pack,
    required this.canAfford,
    required this.isBusy,
    required this.onOpen,
  });

  final PackOffer pack;
  final bool canAfford;
  final bool isBusy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final priceLabel = pack.currency == PackCurrency.diamonds
        ? 'shop.buy_with_diamonds'.tr(namedArgs: {'amount': '${pack.cost}'})
        : 'shop.buy_with_soft_currency'.tr(namedArgs: {'amount': '${pack.cost}'});

    return Opacity(
      opacity: canAfford ? 1 : 0.55,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: canAfford ? AppColors.accent.withValues(alpha: 0.5) : AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.card_giftcard,
              size: 32,
              color: canAfford ? AppColors.accent : AppColors.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              'shop.pack_player_count'.tr(namedArgs: {'count': '${pack.size}'}),
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  minimumSize: Size.zero,
                ),
                onPressed: (canAfford && !isBusy) ? onOpen : null,
                child: isBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(priceLabel, style: const TextStyle(fontSize: 12)),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
