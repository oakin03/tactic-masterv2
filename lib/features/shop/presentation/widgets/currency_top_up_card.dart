// EN: A single real-money diamond top-up card (project doc section 12).
//     [priceLabel] is the store's own localized price string from
//     ProductDetails when IAP is available, or null while products
//     haven't loaded / IAP isn't available on this device — in that case
//     the button is disabled rather than left to fail silently.
//     Deliberately compact (see PackCard's header comment for why — same
//     3-column grid cell overflow risk).
// TR: Tek bir gerçek para elmas bakiye yükleme kartı (proje dokümanı bölüm
//     12). [priceLabel], IAP kullanılabilir olduğunda ProductDetails'ten
//     gelen mağazanın kendi yerelleştirilmiş fiyat string'idir, ya da
//     ürünler henüz yüklenmediğinde/bu cihazda IAP kullanılamadığında
//     null'dır — bu durumda buton sessizce başarısız olmaya bırakılmak
//     yerine devre dışı bırakılır. Bilerek kompakt (aynı 3 sütunlu grid
//     hücresi taşma riski için PackCard'ın başlık yorumuna bakın).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

class CurrencyTopUpCard extends StatelessWidget {
  const CurrencyTopUpCard({
    super.key,
    required this.amount,
    required this.icon,
    required this.priceLabel,
    required this.isBusy,
    required this.onBuy,
  });

  final int amount;
  final IconData icon;
  final String? priceLabel;
  final bool isBusy;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 28, color: AppColors.accent),
          const SizedBox(height: 4),
          Text(
            '$amount', // localization-ok: numeric amount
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
              onPressed: (priceLabel != null && !isBusy) ? onBuy : null,
              child: isBusy
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        priceLabel ?? 'shop.buy_with_real_money'.tr(),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
