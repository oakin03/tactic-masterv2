// EN: Immutable domain model mirroring clubs/{clubId}/achievements/current —
//     the five cumulative counters every achievement's [Achievement.target]
//     is measured against (one counter per AchievementCategory), plus the
//     set of achievement ids already claimed so a claim can't be repeated
//     (same shape as SeasonPass.claimedFreeTiers/claimedPremiumTiers). A
//     brand-new club (no saved document yet) is every counter at zero with
//     nothing claimed — see [AchievementProgress.initial] — mirroring how
//     Lineup.initial/Wallet.zero give every other per-club document a
//     sensible default before it's ever been written.
// TR: clubs/{clubId}/achievements/current dokümanını yansıtan immutable
//     domain modeli — her başarının [Achievement.target]'ının ölçüldüğü beş
//     kümülatif sayaç (her AchievementCategory için bir sayaç), artı bir
//     talebin tekrarlanamaması için zaten talep edilmiş başarı id'lerinin
//     kümesi (SeasonPass.claimedFreeTiers/claimedPremiumTiers ile aynı
//     şekil). Yepyeni bir kulüp (henüz kaydedilmiş bir dokümanı yok) her
//     sayaç sıfırda ve hiçbir şey talep edilmemiş durumdadır — bkz.
//     [AchievementProgress.initial] — Lineup.initial/Wallet.zero'nun diğer
//     her kulüp başına dokümana hiç yazılmadan önce makul bir varsayılan
//     vermesiyle aynı.
import 'achievement.dart';

class AchievementProgress {
  const AchievementProgress({
    required this.totalGoals,
    required this.totalWins,
    required this.totalAppearances,
    required this.totalCleanSheets,
    required this.totalDisciplinedMatches,
    required this.claimedAchievementIds,
  });

  const AchievementProgress.initial()
      : totalGoals = 0,
        totalWins = 0,
        totalAppearances = 0,
        totalCleanSheets = 0,
        totalDisciplinedMatches = 0,
        claimedAchievementIds = const {};

  factory AchievementProgress.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const AchievementProgress.initial();
    return AchievementProgress(
      totalGoals: (data['totalGoals'] as num?)?.toInt() ?? 0,
      totalWins: (data['totalWins'] as num?)?.toInt() ?? 0,
      totalAppearances: (data['totalAppearances'] as num?)?.toInt() ?? 0,
      totalCleanSheets: (data['totalCleanSheets'] as num?)?.toInt() ?? 0,
      totalDisciplinedMatches: (data['totalDisciplinedMatches'] as num?)?.toInt() ?? 0,
      claimedAchievementIds: {
        for (final id in (data['claimedAchievementIds'] as List<dynamic>? ?? const []))
          id as String,
      },
    );
  }

  final int totalGoals;
  final int totalWins;
  final int totalAppearances;
  final int totalCleanSheets;
  final int totalDisciplinedMatches;
  final Set<String> claimedAchievementIds;

  /// EN: The cumulative counter backing [category] — the single place that
  /// maps an AchievementCategory to its AchievementProgress field, so
  /// AchievementsRepository.claim and the screen's progress bars never need
  /// their own copy of this switch.
  /// TR: [category]'nin arkasındaki kümülatif sayaç — bir AchievementCategory'yi
  /// kendi AchievementProgress alanına eşleyen tek yer, böylece
  /// AchievementsRepository.claim ve ekranın ilerleme çubukları bu switch'in
  /// kendi kopyasına ihtiyaç duymaz.
  int valueFor(AchievementCategory category) {
    return switch (category) {
      AchievementCategory.goals => totalGoals,
      AchievementCategory.wins => totalWins,
      AchievementCategory.appearances => totalAppearances,
      AchievementCategory.cleanSheets => totalCleanSheets,
      AchievementCategory.discipline => totalDisciplinedMatches,
    };
  }

  bool isClaimed(String achievementId) => claimedAchievementIds.contains(achievementId);

  AchievementProgress copyWith({
    int? totalGoals,
    int? totalWins,
    int? totalAppearances,
    int? totalCleanSheets,
    int? totalDisciplinedMatches,
    Set<String>? claimedAchievementIds,
  }) {
    return AchievementProgress(
      totalGoals: totalGoals ?? this.totalGoals,
      totalWins: totalWins ?? this.totalWins,
      totalAppearances: totalAppearances ?? this.totalAppearances,
      totalCleanSheets: totalCleanSheets ?? this.totalCleanSheets,
      totalDisciplinedMatches: totalDisciplinedMatches ?? this.totalDisciplinedMatches,
      claimedAchievementIds: claimedAchievementIds ?? this.claimedAchievementIds,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'totalGoals': totalGoals,
        'totalWins': totalWins,
        'totalAppearances': totalAppearances,
        'totalCleanSheets': totalCleanSheets,
        'totalDisciplinedMatches': totalDisciplinedMatches,
        'claimedAchievementIds': claimedAchievementIds.toList(),
      };
}
