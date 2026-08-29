// EN: Shop screen (project doc sections 9/10/12) — wallet balances up top,
//     the 3 gacha player packs (paid in diamonds or club currency, see
//     pack_catalog.dart's static PackOffer list) and a diamond top-up
//     section (real-money IAP, verified by the Cloudflare Worker — see
//     ShopRepository.claimIapPurchase). Manages the BillingService's
//     purchase-stream subscription and fetches ProductDetails for the
//     diamond bundle productIds so the buttons can show the store's own
//     localized price instead of a placeholder. softCurrency changes go
//     straight to Firestore (see ShopRepository/PackOpeningService);
//     diamonds only ever change after a Worker-verified purchase — this
//     screen never grants either balance itself.
// TR: Mağaza ekranı (proje dokümanı bölüm 9/10/12) — üstte cüzdan
//     bakiyeleri, 3 gacha oyuncu paketi (elmas ya da kulüp parasıyla
//     ödenir, bkz. pack_catalog.dart'ın statik PackOffer listesi) ve bir
//     elmas bakiye yükleme bölümü (gerçek para IAP, Cloudflare Worker
//     tarafından doğrulanır — bkz. ShopRepository.claimIapPurchase).
//     BillingService'in satın alma stream aboneliğini yönetir ve elmas
//     paketi productId'leri için ProductDetails getirir, böylece butonlar
//     bir yer tutucu yerine mağazanın kendi yerelleştirilmiş fiyatını
//     gösterebilir. softCurrency değişiklikleri doğrudan Firestore'a gider
//     (bkz. ShopRepository/PackOpeningService); diamonds ise sadece bir
//     Worker tarafından doğrulanmış bir satın almadan sonra değişir — bu
//     ekran her iki bakiyeyi de asla kendisi vermez.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../../club/domain/models/league_type.dart';
import '../../../club/presentation/providers/club_providers.dart';
import '../../../facility/domain/models/club_facilities.dart';
import '../../../facility/domain/models/facility_type.dart';
import '../../../facility/presentation/providers/facility_providers.dart';
import '../../data/billing_service.dart';
import '../../domain/models/pack_offer.dart';
import '../../domain/models/wallet.dart';
import '../../domain/pack_catalog.dart';
import '../providers/shop_providers.dart';
import '../widgets/currency_top_up_card.dart';
import '../widgets/pack_card.dart';

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  late final _billingService = BillingService();

  bool _iapAvailable = false;
  bool _productsRequested = false;
  final Map<String, ProductDetails> _products = {};
  String? _busyId;

  @override
  void initState() {
    super.initState();
    _billingService.listenToPurchaseUpdates(_handleCompletedPurchase);
    _billingService.isAvailable().then((available) {
      if (mounted) setState(() => _iapAvailable = available);
    });
  }

  @override
  void dispose() {
    _billingService.dispose();
    super.dispose();
  }

  Future<void> _loadProductsIfNeeded() async {
    if (!_iapAvailable || _productsRequested) return;
    _productsRequested = true;

    final productIds = diamondPacks.map((p) => p.productId).toSet();
    final products = await _billingService.fetchProducts(productIds);
    if (!mounted) return;
    setState(() => _products.addAll(products));
  }

  Future<void> _handleCompletedPurchase(PurchaseDetails purchase) async {
    final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (idToken == null) return;

    try {
      await ref.read(shopRepositoryProvider).claimIapPurchase(
            idToken: idToken,
            productId: purchase.productID,
            purchaseToken: purchase.verificationData.serverVerificationData,
          );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('shop.purchase_failed'.tr())));
    }
  }

  Future<void> _openPack(PackOffer pack, String clubId, LeagueType leagueType, int youthAcademyLevel) async {
    setState(() => _busyId = pack.id);
    try {
      final players = await ref.read(packOpeningServiceProvider).openPack(
            clubId: clubId,
            packId: pack.id,
            leagueType: leagueType,
            youthAcademyLevel: youthAcademyLevel,
          );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('shop.pack_opened_title'.tr()),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final player in players)
                ListTile(
                  title: Text(player.name), // localization-ok: player name
                  subtitle: Text('${player.position.code} · ${player.overallRating}'), // localization-ok: position code/rating
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('common.close'.tr()),
            ),
          ],
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('shop.insufficient_balance'.tr())));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _buyDiamondPack(DiamondPack pack) async {
    final product = _products[pack.productId];
    if (product == null) return;

    setState(() => _busyId = pack.productId);
    try {
      await _billingService.buy(product);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(currentWalletProvider).value ?? const Wallet.zero();
    final club = ref.watch(currentClubProvider).value;
    final youthAcademyLevel =
        (ref.watch(currentFacilitiesProvider).value ?? const ClubFacilities.initial())
            .levelOf(FacilityType.youthAcademy);

    _loadProductsIfNeeded();

    return Scaffold(
      appBar: AppBar(title: Text('shop.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _WalletBalance(
                    icon: Icons.diamond,
                    label: 'shop.wallet_diamonds'.tr(namedArgs: {'amount': '${wallet.diamonds}'}),
                  ),
                ),
                Container(width: 1, height: 28, color: AppColors.border),
                Expanded(
                  child: _WalletBalance(
                    icon: Icons.monetization_on,
                    label: 'shop.wallet_soft_currency'.tr(namedArgs: {'amount': '${wallet.softCurrency}'}),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => context.push('/home/season-pass'),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.accent),
              ),
              child: Row(
                children: [
                  const Icon(Icons.workspace_premium, color: AppColors.accent),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'shop.pass_button'.tr(),
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.accent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(text: 'shop.packs'.tr()),
          const SizedBox(height: 8),
          if (club == null)
            const Center(child: CircularProgressIndicator())
          else
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.72,
              children: [
                for (final pack in packsCatalog)
                  PackCard(
                    pack: pack,
                    canAfford: (pack.currency == PackCurrency.diamonds
                            ? wallet.diamonds
                            : wallet.softCurrency) >=
                        pack.cost,
                    isBusy: _busyId == pack.id,
                    onOpen: () => _openPack(pack, club.id, club.leagueType, youthAcademyLevel),
                  ),
              ],
            ),
          const SizedBox(height: 24),
          if (!_iapAvailable) ...[
            Text(
              'shop.iap_unavailable'.tr(),
              style: const TextStyle(color: AppColors.warning),
            ),
            const SizedBox(height: 16),
          ],
          _SectionHeader(text: 'shop.diamonds_section'.tr()),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 0.72,
            children: [
              for (final pack in diamondPacks)
                CurrencyTopUpCard(
                  amount: pack.diamonds,
                  icon: Icons.diamond,
                  priceLabel: _products[pack.productId]?.price,
                  isBusy: _busyId == pack.productId,
                  onBuy: () => _buyDiamondPack(pack),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// EN: A single wallet balance readout (icon + "Elmas: 120" style label)
/// used side-by-side in the top wallet strip — split out purely so the
/// diamond and soft-currency halves share one icon+text layout.
/// TR: Üst cüzdan şeridinde yan yana kullanılan tek bir bakiye gösterimi
/// (ikon + "Elmas: 120" tarzı etiket) — sadece elmas ve kulüp parası
/// yarıları aynı ikon+metin yerleşimini paylaşsın diye ayrıldı.
class _WalletBalance extends StatelessWidget {
  const _WalletBalance({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, color: AppColors.accent, size: 20),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// EN: Bold, letter-spaced gold section title (matches tactics_screen's
/// _SectionHeader) used above the packs/diamonds grids.
/// TR: Paketler/elmas grid'lerinin üstünde kullanılan, kalın ve harf
/// aralıklı altın renkli bölüm başlığı (tactics_screen'in _SectionHeader'ı
/// ile aynı).
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accent, letterSpacing: 0.5),
    );
  }
}
