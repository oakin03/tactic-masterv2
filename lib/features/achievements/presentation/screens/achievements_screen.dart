// EN: Achievements screen ("Başarılar" — project owner spec: "başarılar
//     ekranı ekleyeceğiz örneğin 10 gol at, 100 gol at diye ilerlemeli ve
//     elmas vb ödüller kazanılabilecek çok sayıda görev olmalı"): every
//     achievement in achievement_catalog.dart, grouped by category with a
//     bold gold section header per category (same _SectionHeader convention
//     as TacticsScreen), each rendered as an AchievementCard with a progress
//     bar and a claim button. Reached from ClubOverviewScreen's achievements
//     entry point button.
// TR: Başarılar ekranı (proje sahibi talimatı: "başarılar ekranı
//     ekleyeceğiz örneğin 10 gol at, 100 gol at diye ilerlemeli ve elmas vb
//     ödüller kazanılabilecek çok sayıda görev olmalı"):
//     achievement_catalog.dart'taki her başarı, kategoriye göre gruplanmış,
//     her kategori için kalın altın bir bölüm başlığı (TacticsScreen ile
//     aynı _SectionHeader geleneği), her biri bir ilerleme çubuğu ve bir
//     talep butonuyla AchievementCard olarak render edilir.
//     ClubOverviewScreen'in başarılar giriş noktası butonundan ulaşılır.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/features/achievements/data/achievements_repository.dart';
import 'package:tactic_master/features/achievements/domain/achievement_catalog.dart';
import 'package:tactic_master/features/achievements/domain/models/achievement.dart';
import 'package:tactic_master/features/achievements/domain/models/achievement_progress.dart';
import 'package:tactic_master/features/achievements/presentation/providers/achievements_providers.dart';
import 'package:tactic_master/features/achievements/presentation/widgets/achievement_card.dart';

/// EN: Which tr.json key describes a category header/achievement — the one
/// place mapping AchievementCategory to its localization keys, so adding a
/// category later means touching this switch and tr.json only.
/// TR: Bir kategori başlığını/başarısını hangi tr.json anahtarının
/// tanımladığı — AchievementCategory'yi lokalizasyon anahtarlarına eşleyen
/// tek yer, böylece ileride bir kategori eklemek sadece bu switch'e ve
/// tr.json'a dokunmak anlamına gelir.
String _categoryTitleKey(AchievementCategory category) {
  return switch (category) {
    AchievementCategory.goals => 'achievements.category_goals',
    AchievementCategory.wins => 'achievements.category_wins',
    AchievementCategory.appearances => 'achievements.category_appearances',
    AchievementCategory.cleanSheets => 'achievements.category_clean_sheets',
    AchievementCategory.discipline => 'achievements.category_discipline',
  };
}

String _descriptionKey(AchievementCategory category) {
  return switch (category) {
    AchievementCategory.goals => 'achievements.desc_goals',
    AchievementCategory.wins => 'achievements.desc_wins',
    AchievementCategory.appearances => 'achievements.desc_appearances',
    AchievementCategory.cleanSheets => 'achievements.desc_clean_sheets',
    AchievementCategory.discipline => 'achievements.desc_discipline',
  };
}

class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  String? _busyAchievementId;

  Future<void> _claim(String achievementId) async {
    final clubId = FirebaseAuth.instance.currentUser?.uid;
    if (clubId == null) return;

    setState(() => _busyAchievementId = achievementId);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(achievementsRepositoryProvider).claim(clubId, achievementId);
    } on AchievementNotReachedException {
      // EN/TR: A race where the progress stream hasn't caught up yet —
      // nothing to show the player, the button will disable itself once the
      // stream updates.
    } on AchievementAlreadyClaimedException {
      // EN/TR: A race where it was already claimed elsewhere — the stream
      // will reflect it momentarily.
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('achievements.claim_failed'.tr())));
    } finally {
      if (mounted) setState(() => _busyAchievementId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress =
        ref.watch(currentAchievementProgressProvider).value ?? const AchievementProgress.initial();

    return Scaffold(
      appBar: AppBar(title: Text('achievements.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        children: [
          for (final category in AchievementCategory.values) ...[
            _SectionHeader(text: _categoryTitleKey(category).tr()),
            for (final achievement in achievementsForCategory(category))
              AchievementCard(
                description: _descriptionKey(category).tr(namedArgs: {'target': '${achievement.target}'}),
                currentValue: progress.valueFor(category),
                target: achievement.target,
                diamondReward: achievement.diamondReward,
                isClaimed: progress.isClaimed(achievement.id),
                onClaim: (progress.valueFor(category) >= achievement.target &&
                        !progress.isClaimed(achievement.id) &&
                        _busyAchievementId == null)
                    ? () => _claim(achievement.id)
                    : null,
              ),
          ],
        ],
      ),
    );
  }
}

/// EN: Bold gold section header — same visual convention as TacticsScreen's
/// private _SectionHeader widget of the same name.
/// TR: Kalın altın bölüm başlığı — TacticsScreen'in aynı adlı private
/// _SectionHeader widget'ıyla aynı görsel gelenek.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.accent,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
