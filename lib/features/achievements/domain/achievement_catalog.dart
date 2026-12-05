// EN: Static catalog of every achievement in the game (project owner spec:
//     "başarılar ekranı ekleyeceğiz örneğin 10 gol at, 100 gol at diye
//     ilerlemeli ve elmas vb ödüller kazanılabilecek çok sayıda görev olmalı,
//     sarı kart görmeden maç tamamla, gol yemeden maç tamamla vs." — many
//     quests, progressing further, diamond rewards). Five categories, each
//     with several tiers so a club always has a next target in sight:
//     cumulative goals scored (10/50/100/300/1000), cumulative wins
//     (5/20/50/100/250), cumulative appearances i.e. matches played
//     (10/50/100/250), cumulative clean sheets i.e. matches finished without
//     conceding (1/10/30/75), and cumulative disciplined matches i.e.
//     matches finished without a single yellow/red card for the player's own
//     team (1/10/30/75). Hardcoded Dart constants rather than Firestore,
//     same reasoning as pack_catalog.dart/season_pass_catalog.dart (no
//     server to keep numbers secret from, this project has no Cloud
//     Functions). Diamond reward amounts scale with how hard each tier is to
//     reach and are the developer's placeholder per the project plan, tuned after
//     user playtesting.
// TR: Oyundaki her başarının statik kataloğu (proje sahibi talimatı:
//     "başarılar ekranı ekleyeceğiz örneğin 10 gol at, 100 gol at diye
//     ilerlemeli ve elmas vb ödüller kazanılabilecek çok sayıda görev olmalı,
//     sarı kart görmeden maç tamamla, gol yemeden maç tamamla vs." — çok
//     sayıda görev, giderek ilerleyen, elmas ödülleri). Bir kulübün her
//     zaman görünürde bir sonraki hedefi olması için her biri birkaç
//     kademeli beş kategori: kümülatif atılan gol (10/50/100/300/1000),
//     kümülatif galibiyet (5/20/50/100/250), kümülatif maç sayısı yani
//     oynanan maçlar (10/50/100/250), kümülatif gol yemeden bitirilen maç
//     (1/10/30/75), ve kümülatif oyuncunun kendi takımı için tek bir sarı/
//     kırmızı kart görülmeden bitirilen maç (1/10/30/75). Firestore yerine
//     sabit Dart sabitleri, pack_catalog.dart/season_pass_catalog.dart ile
//     aynı gerekçe (sayıları gizleyecek bir sunucu yok, bu projenin Cloud
//     Functions'ı yok). Elmas ödül miktarları her kademeye ulaşmanın ne
//     kadar zor olduğuna göre ölçeklenir ve proje planına göre geliştiricinin
//     yer tutucusudur, kullanıcı playtest'i sonrası ince ayar yapılacak.
import 'models/achievement.dart';

const achievementCatalog = <Achievement>[
  // EN/TR: Goals — cumulative goals scored by the club across all matches.
  Achievement(id: 'goals_10', category: AchievementCategory.goals, target: 10, diamondReward: 5),
  Achievement(id: 'goals_50', category: AchievementCategory.goals, target: 50, diamondReward: 15),
  Achievement(id: 'goals_100', category: AchievementCategory.goals, target: 100, diamondReward: 30),
  Achievement(id: 'goals_300', category: AchievementCategory.goals, target: 300, diamondReward: 80),
  Achievement(id: 'goals_1000', category: AchievementCategory.goals, target: 1000, diamondReward: 250),

  // EN/TR: Wins — cumulative match wins.
  Achievement(id: 'wins_5', category: AchievementCategory.wins, target: 5, diamondReward: 8),
  Achievement(id: 'wins_20', category: AchievementCategory.wins, target: 20, diamondReward: 20),
  Achievement(id: 'wins_50', category: AchievementCategory.wins, target: 50, diamondReward: 45),
  Achievement(id: 'wins_100', category: AchievementCategory.wins, target: 100, diamondReward: 90),
  Achievement(id: 'wins_250', category: AchievementCategory.wins, target: 250, diamondReward: 220),

  // EN/TR: Appearances — cumulative matches played.
  Achievement(id: 'appearances_10', category: AchievementCategory.appearances, target: 10, diamondReward: 5),
  Achievement(id: 'appearances_50', category: AchievementCategory.appearances, target: 50, diamondReward: 15),
  Achievement(id: 'appearances_100', category: AchievementCategory.appearances, target: 100, diamondReward: 30),
  Achievement(id: 'appearances_250', category: AchievementCategory.appearances, target: 250, diamondReward: 70),

  // EN/TR: Clean sheets — cumulative matches finished without conceding.
  Achievement(id: 'clean_sheets_1', category: AchievementCategory.cleanSheets, target: 1, diamondReward: 5),
  Achievement(id: 'clean_sheets_10', category: AchievementCategory.cleanSheets, target: 10, diamondReward: 15),
  Achievement(id: 'clean_sheets_30', category: AchievementCategory.cleanSheets, target: 30, diamondReward: 40),
  Achievement(id: 'clean_sheets_75', category: AchievementCategory.cleanSheets, target: 75, diamondReward: 100),

  // EN/TR: Discipline — cumulative matches finished without a single
  // yellow/red card for the player's own team.
  Achievement(id: 'discipline_1', category: AchievementCategory.discipline, target: 1, diamondReward: 5),
  Achievement(id: 'discipline_10', category: AchievementCategory.discipline, target: 10, diamondReward: 15),
  Achievement(id: 'discipline_30', category: AchievementCategory.discipline, target: 30, diamondReward: 40),
  Achievement(id: 'discipline_75', category: AchievementCategory.discipline, target: 75, diamondReward: 100),
];

/// EN: All catalog achievements for [category], in ascending target order —
/// the order they're already declared in above, relied upon by the screen
/// to render tiers low-to-high without re-sorting.
/// TR: [category] için kataloğun tüm başarıları, artan hedef sırasında —
/// yukarıda zaten bildirildiği sıra; ekran, kademeleri yeniden sıralamadan
/// düşükten yükseğe render etmek için buna güvenir.
List<Achievement> achievementsForCategory(AchievementCategory category) {
  return achievementCatalog.where((achievement) => achievement.category == category).toList();
}

Achievement achievementById(String id) {
  return achievementCatalog.firstWhere(
    (achievement) => achievement.id == id,
    orElse: () => throw ArgumentError('Unknown achievement id: $id'),
  );
}
