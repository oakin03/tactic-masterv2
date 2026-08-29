// EN: Thin wrapper around the `in_app_purchase` plugin (project doc
//     section 12 — Google Play Billing). Deliberately does nothing more
//     than start a purchase and surface completed ones: it never grants
//     currency itself — every completed purchase is handed to
//     ShopRepository.validateIapReceipt, which is the only place a balance
//     can change (see functions/src/billing/validateIapReceipt.ts for why
//     that must be server-side). `isAvailable()` returns false on most
//     emulators/devices without Play Store — callers should hide the
//     real-money buttons rather than let a purchase attempt fail silently.
// TR: `in_app_purchase` eklentisinin ince bir sarmalayıcısı (proje
//     dokümanı bölüm 12 — Google Play Billing). Bilerek bir satın almayı
//     başlatmak ve tamamlananları yüzeye çıkarmak dışında hiçbir şey
//     yapmaz: kendisi asla para vermez — tamamlanan her satın alma,
//     bakiyenin değişebileceği tek yer olan ShopRepository.
//     validateIapReceipt'e iletilir (bunun neden sunucu tarafında olması
//     gerektiği için bkz. functions/src/billing/validateIapReceipt.ts).
//     `isAvailable()` Play Store'suz çoğu emülatörde/cihazda false döner —
//     çağıranlar bir satın alma denemesinin sessizce başarısız olmasına
//     izin vermek yerine gerçek para butonlarını gizlemeli.
import 'dart:async';

import 'package:in_app_purchase/in_app_purchase.dart';

class BillingService {
  BillingService({InAppPurchase? inAppPurchase})
      : _iap = inAppPurchase ?? InAppPurchase.instance;

  final InAppPurchase _iap;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  Future<bool> isAvailable() => _iap.isAvailable();

  Future<Map<String, ProductDetails>> fetchProducts(Set<String> productIds) async {
    final response = await _iap.queryProductDetails(productIds);
    return {for (final product in response.productDetails) product.id: product};
  }

  /// EN: [onPurchaseCompleted] is called for every purchased/restored
  /// transaction; the plugin is told the purchase was handled right after,
  /// regardless of whether the callback's own server call succeeds — a
  /// failed validateIapReceipt call is retried by the caller's own error
  /// handling, not by re-delivering the same platform transaction.
  /// TR: [onPurchaseCompleted], satın alınmış/geri yüklenmiş her işlem
  /// için çağrılır; hemen ardından eklentiye satın almanın işlendiği
  /// söylenir, callback'in kendi sunucu çağrısının başarılı olup
  /// olmadığından bağımsız olarak — başarısız bir validateIapReceipt
  /// çağrısı, aynı platform işlemini yeniden teslim ederek değil,
  /// çağıranın kendi hata yönetimiyle tekrar denenir.
  void listenToPurchaseUpdates(
    void Function(PurchaseDetails purchase) onPurchaseCompleted,
  ) {
    _subscription = _iap.purchaseStream.listen((purchases) {
      for (final purchase in purchases) {
        if (purchase.status == PurchaseStatus.purchased ||
            purchase.status == PurchaseStatus.restored) {
          onPurchaseCompleted(purchase);
        }
        if (purchase.pendingCompletePurchase) {
          _iap.completePurchase(purchase);
        }
      }
    });
  }

  Future<void> buy(ProductDetails product) {
    return _iap.buyConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  /// EN: For a one-time unlock rather than a repeatable top-up (Faz 14 —
  /// the season pass premium track: you buy it once per season, not
  /// consumed and re-purchased like a diamond bundle).
  /// TR: Tekrarlanabilir bir bakiye yüklemesi yerine bir kerelik bir açma
  /// için (Faz 14 — pass sisteminin premium hattı: sezon başına bir kez
  /// satın alınır, bir elmas paketi gibi tüketilip yeniden satın alınmaz).
  Future<void> buyNonConsumable(ProductDetails product) {
    return _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
  }

  void dispose() => _subscription?.cancel();
}
