// EN: Pure league-progression math (project doc section 8.1 — 4 league
//     types, each with levels 5 down to 1, lowest level number = highest
//     tier). Promotion moves one level up within a type, or into the next
//     type at level 5 once level 1 is cleared. Platinum level 1 is the
//     ceiling — no further promotion. Kept separate from any
//     Firestore/repository code so it's trivially unit-testable.
// TR: Saf lig ilerleme matematiği (proje dokümanı bölüm 8.1 — 4 lig türü,
//     her biri 5'ten 1'e kadar seviyelere sahip, en düşük seviye numarası =
//     en yüksek kademe). Terfi, bir tür içinde bir seviye yukarı çıkar, ya
//     da seviye 1 tamamlandığında bir sonraki türe seviye 5'ten girer.
//     Platinum seviye 1 tavandır — daha fazla terfi yok. Herhangi bir
//     Firestore/repository kodundan ayrı tutulur, böylece kolayca birim
//     testi yazılabilir.
import 'models/league_type.dart';

const _typeOrder = [
  LeagueType.bronze,
  LeagueType.silver,
  LeagueType.gold,
  LeagueType.platinum,
];

/// EN: Returns the (type, level) reached after one promotion from
/// [currentType]/[currentLevel], or null if already at the ceiling
/// (Platinum 1).
/// TR: [currentType]/[currentLevel]'den bir terfi sonrası ulaşılan
/// (tür, seviye)'yi döner; zaten tavandaysa (Platinum 1) null döner.
(LeagueType, int)? nextLeague(LeagueType currentType, int currentLevel) {
  if (currentLevel > 1) {
    return (currentType, currentLevel - 1);
  }

  final typeIndex = _typeOrder.indexOf(currentType);
  final nextTypeIndex = typeIndex + 1;
  if (nextTypeIndex >= _typeOrder.length) {
    return null;
  }
  return (_typeOrder[nextTypeIndex], 5);
}

/// EN: The mirror image of [nextLeague] — returns the (type, level) reached
/// after one relegation from [currentType]/[currentLevel] (Faz 11 — a
/// round-robin season's bottom 2 clubs drop down), or null if already at
/// the floor (Bronze 5).
/// TR: [nextLeague]'in aynası — [currentType]/[currentLevel]'den bir küme
/// düşme sonrası ulaşılan (tür, seviye)'yi döner (Faz 11 — bir round-robin
/// sezonunun son 2 kulübü küme düşer), zaten tabandaysa (Bronze 5) null
/// döner.
(LeagueType, int)? previousLeague(LeagueType currentType, int currentLevel) {
  if (currentLevel < 5) {
    return (currentType, currentLevel + 1);
  }

  final typeIndex = _typeOrder.indexOf(currentType);
  final previousTypeIndex = typeIndex - 1;
  if (previousTypeIndex < 0) {
    return null;
  }
  return (_typeOrder[previousTypeIndex], 1);
}
