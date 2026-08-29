// EN: Season pass screen (Faz 14, project doc's "pass sistemi"): an XP
//     progress header, an "Unlock Premium" real-money button (same
//     BillingService/ShopRepository.claimIapPurchase Worker flow ShopScreen
//     uses for diamonds — see season_pass_repository.dart's header for why
//     no new server-verification code path was needed), and one
//     SeasonPassTierRow per tier. Reached from ShopScreen's "Pass" button.
// TR: Pass sistemi ekranı (Faz 14, proje dokümanının "pass sistemi"): bir
//     XP ilerleme başlığı, gerçek para "Premium'u Aç" butonu (ShopScreen'in
//     elmas için kullandığı aynı BillingService/ShopRepository.
//     claimIapPurchase Worker akışı — neden yeni bir sunucu doğrulama kod
//     yolu gerekmediği için bkz. season_pass_repository.dart'ın başlığı),
//     ve kademe başına bir SeasonPassTierRow. ShopScreen'in "Pass"
//     butonundan ulaşılır.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/season_pass/domain/models/season_pass.dart';
import 'package:tactic_master/features/season_pass/domain/season_pass_catalog.dart';
import 'package:tactic_master/features/season_pass/presentation/providers/season_pass_providers.dart';
import 'package:tactic_master/features/season_pass/presentation/widgets/season_pass_tier_row.dart';
import 'package:tactic_master/features/shop/data/billing_service.dart';
import 'package:tactic_master/features/shop/presentation/providers/shop_providers.dart';

class SeasonPassScreen extends ConsumerStatefulWidget {
  const SeasonPassScreen({super.key});

  @override
  ConsumerState<SeasonPassScreen> createState() => _SeasonPassScreenState();
}

class _SeasonPassScreenState extends ConsumerState<SeasonPassScreen> {
  late final _billingService = BillingService();

  bool _iapAvailable = false;
  ProductDetails? _premiumProduct;
  bool _isUnlockBusy = false;
  int? _busyClaimTier;

  @override
  void initState() {
    super.initState();
    _billingService.listenToPurchaseUpdates(_handleCompletedPurchase);
    _billingService.isAvailable().then((available) async {
      if (!mounted || !available) return;
      setState(() => _iapAvailable = true);
      final products = await _billingService.fetchProducts({seasonPassPremiumProductId});
      if (mounted) setState(() => _premiumProduct = products[seasonPassPremiumProductId]);
    });
  }

  @override
  void dispose() {
    _billingService.dispose();
    super.dispose();
  }

  Future<void> _handleCompletedPurchase(PurchaseDetails purchase) async {
    if (purchase.productID != seasonPassPremiumProductId) return;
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

  Future<void> _unlockPremium() async {
    final product = _premiumProduct;
    if (product == null) return;
    setState(() => _isUnlockBusy = true);
    try {
      await _billingService.buyNonConsumable(product);
    } finally {
      if (mounted) setState(() => _isUnlockBusy = false);
    }
  }

  Future<void> _claim(int tier, {required bool premium}) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;

    setState(() => _busyClaimTier = tier);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final repository = ref.read(seasonPassRepositoryProvider);
      if (premium) {
        await repository.claimPremiumTierReward(clubId, tier);
      } else {
        await repository.claimFreeTierReward(clubId, tier);
      }
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('season_pass.claim_failed'.tr())));
    } finally {
      if (mounted) setState(() => _busyClaimTier = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pass = ref.watch(currentSeasonPassProvider).value ?? const SeasonPass.initial();
    final tier = tierAtXp(pass.xp);
    final xpIntoTier = pass.xp - tier * xpPerTier;
    final progress = tier >= maxSeasonPassTier ? 1.0 : xpIntoTier / xpPerTier;

    return Scaffold(
      appBar: AppBar(title: Text('season_pass.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Text(
                  'season_pass.tier_progress'.tr(namedArgs: {'tier': '$tier', 'max': '$maxSeasonPassTier'}),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: AppColors.surfaceElevated,
                    valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                  ),
                ),
                if (!pass.premiumUnlocked && !kSeasonPassPremiumFreeForTesting) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (_iapAvailable && _premiumProduct != null && !_isUnlockBusy)
                          ? _unlockPremium
                          : null,
                      icon: _isUnlockBusy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.workspace_premium),
                      label: Text(_premiumProduct?.price ?? 'season_pass.unlock_premium'.tr()),
                    ),
                  ),
                  if (!_iapAvailable) ...[
                    const SizedBox(height: 8),
                    Text(
                      'shop.iap_unavailable'.tr(),
                      style: const TextStyle(color: AppColors.warning, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var t = 1; t <= maxSeasonPassTier; t++)
            SeasonPassTierRow(
              tier: t,
              isReached: tier >= t,
              freeReward: freeRewardSoftCurrency(t),
              isFreeClaimed: pass.claimedFreeTiers.contains(t),
              onClaimFree: _busyClaimTier != null ? null : () => _claim(t, premium: false),
              premiumReward: premiumRewardSoftCurrency(t),
              isPremiumUnlocked: pass.premiumUnlocked || kSeasonPassPremiumFreeForTesting,
              isPremiumClaimed: pass.claimedPremiumTiers.contains(t),
              onClaimPremium: _busyClaimTier != null ? null : () => _claim(t, premium: true),
            ),
        ],
      ),
    );
  }
}
