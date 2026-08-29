// EN: The 4-box training grid (Faz 18, project owner spec: "antrenman
//     bölümü eklemeni istiyorum 4 antrenman kutucuğu olacak buralara
//     oyuncular yerleştirebileceğiz, başta sadece ilk antrenman alanı açık
//     olacak diğer 3 ü kapalı olacak, antrenman tesisi geliştikçe diğer
//     alanlar da açılacak"). Each box is one of three states: locked (grey,
//     lock icon, shows the Training Ground level needed), empty-and-
//     unlocked (dashed "+" tile — tap opens a squad picker), or occupied
//     (player photo/name + live countdown + rush actions, same "reklam
//     izle"/"elmasla bitir" pattern as FacilityCard). A player already in
//     ANY slot, or already assigned to a formation/bench slot in the saved
//     Lineup elsewhere, can still technically be dragged into a match
//     lineup by the tactics screen — the actual "antrenmana koyulan oyuncu
//     maçta oynayamayacak" exclusion happens at matchday squad-building
//     time (see pre_match_screen.dart), not here, since this grid has no
//     way to edit the saved Lineup itself.
// TR: 4 kutucuklu antrenman ızgarası (Faz 18, proje sahibi talimatı:
//     "antrenman bölümü eklemeni istiyorum 4 antrenman kutucuğu olacak
//     buralara oyuncular yerleştirebileceğiz, başta sadece ilk antrenman
//     alanı açık olacak diğer 3 ü kapalı olacak, antrenman tesisi
//     geliştikçe diğer alanlar da açılacak"). Her kutucuk üç durumdan
//     biridir: kilitli (gri, kilit ikonu, gereken Antrenman Sahası
//     seviyesini gösterir), boş-ve-açık (kesikli "+" karo — dokununca bir
//     kadro seçici açılır), ya da dolu (oyuncu fotoğrafı/ismi + canlı geri
//     sayım + hızlandırma aksiyonları, FacilityCard ile aynı "reklam izle"/
//     "elmasla bitir" deseni). Herhangi bir kutucukta zaten olan, ya da
//     başka bir yerde kaydedilmiş Lineup'ta bir formasyon/yedek slotuna
//     zaten atanmış bir oyuncu, teknik olarak taktik ekranı tarafından hâlâ
//     bir maç dizilişine sürüklenebilir — gerçek "antrenmana koyulan oyuncu
//     maçta oynayamayacak" hariç tutulması maçday kadro oluşturma anında
//     olur (bkz. pre_match_screen.dart), burada değil, çünkü bu ızgaranın
//     kaydedilmiş Lineup'ın kendisini düzenlemenin bir yolu yok.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/widgets/countdown_timer_text.dart';
import 'package:tactic_master/core/widgets/player_photo.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';

import '../../domain/models/club_training.dart';

class TrainingSlotGrid extends StatelessWidget {
  const TrainingSlotGrid({
    super.key,
    required this.training,
    required this.squad,
    required this.unlockedCount,
    required this.busySlotIndex,
    required this.onTapEmptySlot,
    required this.onRushWithAd,
    required this.onRushWithDiamonds,
    required this.onDue,
  });

  final ClubTraining training;
  final List<Player> squad;
  final int unlockedCount;
  final int? busySlotIndex;
  final ValueChanged<int> onTapEmptySlot;
  final ValueChanged<int> onRushWithAd;
  final ValueChanged<int> onRushWithDiamonds;
  final ValueChanged<int> onDue;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.15,
      children: [
        for (var index = 0; index < trainingSlotCount; index++) _buildSlot(context, index),
      ],
    );
  }

  Widget _buildSlot(BuildContext context, int index) {
    final locked = index >= unlockedCount;
    final slot = training.slotAt(index);

    if (locked) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, color: AppColors.textSecondary, size: 28),
            const SizedBox(height: 6),
            Text(
              'training.locked_slot'.tr(namedArgs: {'level': '${index + 1}'}),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    if (slot == null) {
      return GestureDetector(
        onTap: () => onTapEmptySlot(index),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, style: BorderStyle.solid),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.add_circle_outline, color: AppColors.accent, size: 32),
        ),
      );
    }

    final player = squad.where((p) => p.id == slot.playerId).firstOrNull;
    final isBusy = busySlotIndex == index;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(width: 40, height: 40, child: PlayerAvatarImage(playerId: slot.playerId)),
          const SizedBox(height: 4),
          Text(
            player?.name ?? '', // localization-ok: player name
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          CountdownTimerText(
            completesAt: slot.completesAt,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.accent),
            onDue: () => onDue(index),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: isBusy ? null : () => onRushWithAd(index),
                icon: const Icon(Icons.play_circle_outline, size: 18),
                color: AppColors.textSecondary,
                tooltip: 'facility.rush_ad_button'.tr(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 10),
              IconButton(
                onPressed: isBusy ? null : () => onRushWithDiamonds(index),
                icon: const Icon(Icons.diamond, size: 18),
                color: AppColors.accent,
                tooltip: 'facility.rush_diamonds_button'.tr(),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
