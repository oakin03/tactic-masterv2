// EN: Facility screen (Faz 13, project doc's "tesis sistemi"; Faz 18
//     redesign — project owner spec: "tesis geliştirme ekranı yapacaksın...
//     ayrıca antrenman bölümü eklemeni istiyorum"). Two tabs sharing one
//     wallet strip: "Tesisler" (one FacilityCard per FacilityType, now
//     time-based — see facility_card.dart) and "Antrenman" (the 4-box
//     training grid — see training_slot_grid.dart), paired on the same
//     screen because the Training Ground facility's level directly controls
//     how many training boxes are unlocked. Both tabs periodically call
//     their repository's resolveDue* method (on open, every 20s while
//     visible, and whenever a countdown visibly reaches zero) since this
//     project has no server cron to finalize a real-time timer on its own —
//     see FacilityRepository.resolveDueUpgrades' header for why.
// TR: Tesis ekranı (Faz 13, proje dokümanının "tesis sistemi"; Faz 18
//     yeniden tasarımı — proje sahibi talimatı: "tesis geliştirme ekranı
//     yapacaksın... ayrıca antrenman bölümü eklemeni istiyorum"). Tek bir
//     cüzdan şeridini paylaşan iki sekme: "Tesisler" (her FacilityType için
//     bir FacilityCard, artık zaman tabanlı — bkz. facility_card.dart) ve
//     "Antrenman" (4 kutucuklu antrenman ızgarası — bkz.
//     training_slot_grid.dart), aynı ekranda eşleştirildi çünkü Antrenman
//     Sahası tesisinin seviyesi kaç antrenman kutucuğunun açık olduğunu
//     doğrudan kontrol ediyor. Her iki sekme de periyodik olarak kendi
//     repository'sinin resolveDue* metodunu çağırır (açılışta, görünürken
//     her 20 saniyede bir, ve bir geri sayım görünür şekilde sıfıra
//     ulaştığında) çünkü bu projede gerçek zamanlı bir sayacı kendiliğinden
//     sonlandıracak bir sunucu cron'u yok — nedeni için
//     FacilityRepository.resolveDueUpgrades'in başlığına bakın.
import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/facility/data/facility_repository.dart';
import 'package:tactic_master/features/facility/domain/models/club_facilities.dart';
import 'package:tactic_master/features/facility/domain/models/facility_type.dart';
import 'package:tactic_master/features/facility/presentation/providers/facility_providers.dart';
import 'package:tactic_master/features/facility/presentation/widgets/facility_card.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/presentation/providers/squad_providers.dart';
import 'package:tactic_master/features/shop/domain/models/wallet.dart';
import 'package:tactic_master/features/shop/presentation/providers/shop_providers.dart';
import 'package:tactic_master/features/training/domain/models/club_training.dart';
import 'package:tactic_master/features/training/presentation/providers/training_providers.dart';
import 'package:tactic_master/features/training/presentation/widgets/training_slot_grid.dart';

class FacilityScreen extends ConsumerStatefulWidget {
  const FacilityScreen({super.key});

  @override
  ConsumerState<FacilityScreen> createState() => _FacilityScreenState();
}

class _FacilityScreenState extends ConsumerState<FacilityScreen> {
  FacilityType? _busyType;
  int? _busySlotIndex;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _resolveDue();
    _pollTimer = Timer.periodic(const Duration(seconds: 20), (_) => _resolveDue());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  void _resolveDue() {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    final facilities = ref.read(currentFacilitiesProvider).value ?? const ClubFacilities.initial();
    ref.read(facilityRepositoryProvider).resolveDueUpgrades(clubId);
    ref.read(trainingRepositoryProvider).resolveDueSlots(
          clubId,
          trainingGroundLevel: facilities.levelOf(FacilityType.trainingGround),
          medicalCenterLevel: facilities.levelOf(FacilityType.medicalCenter),
        );
  }

  Future<void> _startUpgrade(FacilityType type) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;

    setState(() => _busyType = type);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(facilityRepositoryProvider).startUpgrade(clubId, type);
    } on FacilityMaxLevelException {
      messenger.showSnackBar(SnackBar(content: Text('facility.max_level_badge'.tr())));
    } on FacilityAlreadyUpgradingException {
      // EN/TR: A race where the upgrade already started elsewhere — the
      // stream will reflect it momentarily, nothing more to do here.
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('facility.insufficient_balance'.tr())));
    } finally {
      if (mounted) setState(() => _busyType = null);
    }
  }

  Future<void> _rushFacilityWithAd(FacilityType type) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    await ref.read(facilityRepositoryProvider).rushWithAd(clubId, type);
  }

  Future<void> _rushFacilityWithDiamonds(FacilityType type) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(facilityRepositoryProvider).rushWithDiamonds(clubId, type);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('facility.insufficient_balance'.tr())));
    }
  }

  Future<void> _pickPlayerForSlot(int slotIndex, List<Player> available, int trainingGroundLevel) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    final messenger = ScaffoldMessenger.of(context);

    final selected = await showModalBottomSheet<Player>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('training.pick_player_title'.tr(), style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final player in available)
              ListTile(
                title: Text(player.name), // localization-ok: player name
                subtitle: Text('${player.position.code} · ${player.overallRating}'), // localization-ok: position + rating
                onTap: () => Navigator.of(context).pop(player),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;

    setState(() => _busySlotIndex = slotIndex);
    try {
      await ref.read(trainingRepositoryProvider).startTraining(
            clubId,
            slotIndex: slotIndex,
            playerId: selected.id,
            trainingGroundLevel: trainingGroundLevel,
          );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('training.start_failed'.tr())));
    } finally {
      if (mounted) setState(() => _busySlotIndex = null);
    }
  }

  Future<void> _rushTrainingWithAd(int slotIndex, int trainingGroundLevel, int medicalCenterLevel) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    await ref.read(trainingRepositoryProvider).rushWithAd(
          clubId,
          slotIndex,
          trainingGroundLevel: trainingGroundLevel,
          medicalCenterLevel: medicalCenterLevel,
        );
  }

  Future<void> _rushTrainingWithDiamonds(int slotIndex, int trainingGroundLevel, int medicalCenterLevel) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(trainingRepositoryProvider).rushWithDiamonds(
            clubId,
            slotIndex,
            trainingGroundLevel: trainingGroundLevel,
            medicalCenterLevel: medicalCenterLevel,
          );
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('facility.insufficient_balance'.tr())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final wallet = ref.watch(currentWalletProvider).value ?? const Wallet.zero();
    final facilities = ref.watch(currentFacilitiesProvider).value ?? const ClubFacilities.initial();
    final training = ref.watch(currentTrainingProvider).value ?? const ClubTraining.initial();
    final squad = ref.watch(currentSquadProvider).value ?? const <Player>[];
    final trainingGroundLevel = facilities.levelOf(FacilityType.trainingGround);
    final medicalCenterLevel = facilities.levelOf(FacilityType.medicalCenter);
    final unlockedSlots = unlockedTrainingSlotCount(trainingGroundLevel);
    final availablePlayers =
        squad.where((p) => !training.trainingPlayerIds.contains(p.id)).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('facility.title'.tr()),
          bottom: TabBar(
            tabs: [
              Tab(text: 'facility.tab_facilities'.tr()),
              Tab(text: 'facility.tab_training'.tr()),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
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
            ),
            Expanded(
              child: TabBarView(
                children: [
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      for (final type in FacilityType.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: FacilityCard(
                            type: type,
                            level: facilities.levelOf(type),
                            cost: facilities.costToUpgrade(type),
                            canAfford: (facilities.costToUpgrade(type) ?? 0) <=
                                (type.currency == FacilityCurrency.diamonds ? wallet.diamonds : wallet.softCurrency),
                            isBusy: _busyType == type,
                            onUpgrade: () => _startUpgrade(type),
                            upgradeCompletesAt: facilities.pendingUpgradeCompletesAt[type],
                            diamondBalance: wallet.diamonds,
                            onRushWithAd: () => _rushFacilityWithAd(type),
                            onRushWithDiamonds: () => _rushFacilityWithDiamonds(type),
                            onDue: _resolveDue,
                          ),
                        ),
                    ],
                  ),
                  ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Text(
                        'training.description'.tr(),
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),
                      TrainingSlotGrid(
                        training: training,
                        squad: squad,
                        unlockedCount: unlockedSlots,
                        busySlotIndex: _busySlotIndex,
                        onTapEmptySlot: (index) => _pickPlayerForSlot(index, availablePlayers, trainingGroundLevel),
                        onRushWithAd: (index) => _rushTrainingWithAd(index, trainingGroundLevel, medicalCenterLevel),
                        onRushWithDiamonds: (index) =>
                            _rushTrainingWithDiamonds(index, trainingGroundLevel, medicalCenterLevel),
                        onDue: (_) => _resolveDue(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// EN: A single wallet balance readout (icon + "Elmas: 120" style label)
/// used side-by-side in the top wallet strip — same layout convention as
/// ShopScreen's equivalent private widget of the same name.
/// TR: Üst cüzdan şeridinde yan yana kullanılan tek bir bakiye gösterimi
/// (ikon + "Elmas: 120" tarzı etiket) — ShopScreen'in aynı adlı eşdeğer
/// private widget'ıyla aynı yerleşim geleneği.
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
