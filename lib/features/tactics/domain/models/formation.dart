// EN: Static catalog of selectable formations — 10 classic variants (Faz 10:
//     4-3-3, 4-3-3A, 4-4-2, 3-5-2, 4-2-3-1, 3-4-3, 5-3-2, 4-1-4-1, 4-4-1-1,
//     4-2-2-2). Each formation is 11 fixed slots (1 goalkeeper + 10
//     outfield), every slot carrying the PlayerPosition it expects and a
//     fractional (0..1) pitch coordinate used to lay it out on a vertical
//     pitch (y=0 own goal, y=1 opponent goal). The exact tactical behavior
//     differences between formations are a match-engine concern for later
//     phases — this only decides layout and the "wrong position" check.
// TR: Seçilebilir formasyonların statik kataloğu — 10 klasik varyant (Faz 10:
//     4-3-3, 4-3-3A, 4-4-2, 3-5-2, 4-2-3-1, 3-4-3, 5-3-2, 4-1-4-1, 4-4-1-1,
//     4-2-2-2). Her formasyon 11 sabit slottan oluşur (1 kaleci + 10 saha
//     oyuncusu), her slot beklediği PlayerPosition'ı ve dikey sahada (y=0
//     kendi kalesi, y=1 rakip kalesi) yerleşimi belirleyen kesirli (0..1) bir
//     koordinat taşır. Formasyonlar arası taktiksel davranış farkları
//     sonraki fazlardaki maç motorunun konusu — bu sadece yerleşimi ve
//     "yanlış pozisyon" kontrolünü belirler.
import '../../../player/domain/models/player_position.dart';

class FormationSlot {
  const FormationSlot({
    required this.id,
    required this.position,
    required this.x,
    required this.y,
  });

  final String id;
  final PlayerPosition position;

  /// EN: Fractional pitch coordinates, both in [0, 1].
  /// TR: [0, 1] aralığında kesirli saha koordinatları.
  final double x;
  final double y;
}

class Formation {
  const Formation({
    required this.id,
    required this.displayName,
    required this.slots,
  });

  final String id;
  final String displayName;
  final List<FormationSlot> slots;
}

// EN: Row y-coordinates shared by every formation, spaced generously enough
//     that a PlayerCard (avatar + name label) never overlaps the row above
//     or below it on the pitch.
// TR: Her formasyonun paylaştığı satır y-koordinatları; sahada bir
//     PlayerCard'ın (avatar + isim etiketi) üstündeki veya altındaki satırla
//     asla çakışmayacağı kadar geniş aralıklı.
const _kGoalkeeperY = 0.92;
const _kDefenseY = 0.74;
const _kDefensiveMidY = 0.58;
const _kMidfieldY = 0.42;
const _kAttackingMidY = 0.42;
const _kWingY = 0.26;
const _kStrikerY = 0.10;

const _kGoalkeeper = FormationSlot(
  id: 'gk',
  position: PlayerPosition.goalkeeper,
  x: 0.5,
  y: _kGoalkeeperY,
);

const kFormations = <Formation>[
  Formation(
    id: '4-3-3',
    displayName: '4-3-3',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'cdm', position: PlayerPosition.defensiveMidfielder, x: 0.5, y: _kDefensiveMidY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.3, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.7, y: _kMidfieldY),
      FormationSlot(id: 'lw', position: PlayerPosition.leftWinger, x: 0.15, y: _kWingY),
      FormationSlot(id: 'st', position: PlayerPosition.striker, x: 0.5, y: _kStrikerY),
      FormationSlot(id: 'rw', position: PlayerPosition.rightWinger, x: 0.85, y: _kWingY),
    ],
  ),
  Formation(
    id: '4-3-3a',
    displayName: '4-3-3A',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.3, y: _kDefensiveMidY),
      FormationSlot(id: 'cam', position: PlayerPosition.attackingMidfielder, x: 0.5, y: _kAttackingMidY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.7, y: _kDefensiveMidY),
      FormationSlot(id: 'lw', position: PlayerPosition.leftWinger, x: 0.12, y: _kWingY),
      FormationSlot(id: 'st', position: PlayerPosition.striker, x: 0.5, y: _kStrikerY),
      FormationSlot(id: 'rw', position: PlayerPosition.rightWinger, x: 0.88, y: _kWingY),
    ],
  ),
  Formation(
    id: '4-4-2',
    displayName: '4-4-2',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'lm', position: PlayerPosition.leftMidfielder, x: 0.15, y: _kMidfieldY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.38, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.62, y: _kMidfieldY),
      FormationSlot(id: 'rm', position: PlayerPosition.rightMidfielder, x: 0.85, y: _kMidfieldY),
      FormationSlot(id: 'st1', position: PlayerPosition.striker, x: 0.38, y: _kStrikerY),
      FormationSlot(id: 'st2', position: PlayerPosition.striker, x: 0.62, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '3-5-2',
    displayName: '3-5-2',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.25, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.5, y: _kDefenseY),
      FormationSlot(id: 'cb3', position: PlayerPosition.centerBack, x: 0.75, y: _kDefenseY),
      FormationSlot(id: 'lm', position: PlayerPosition.leftMidfielder, x: 0.1, y: _kDefensiveMidY),
      FormationSlot(id: 'cdm', position: PlayerPosition.defensiveMidfielder, x: 0.5, y: _kDefensiveMidY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.35, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.65, y: _kMidfieldY),
      FormationSlot(id: 'rm', position: PlayerPosition.rightMidfielder, x: 0.9, y: _kDefensiveMidY),
      FormationSlot(id: 'st1', position: PlayerPosition.striker, x: 0.38, y: _kStrikerY),
      FormationSlot(id: 'st2', position: PlayerPosition.striker, x: 0.62, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '4-2-3-1',
    displayName: '4-2-3-1',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'cdm1', position: PlayerPosition.defensiveMidfielder, x: 0.35, y: _kDefensiveMidY),
      FormationSlot(id: 'cdm2', position: PlayerPosition.defensiveMidfielder, x: 0.65, y: _kDefensiveMidY),
      FormationSlot(id: 'lm', position: PlayerPosition.leftMidfielder, x: 0.15, y: _kAttackingMidY),
      FormationSlot(id: 'cam', position: PlayerPosition.attackingMidfielder, x: 0.5, y: _kAttackingMidY),
      FormationSlot(id: 'rm', position: PlayerPosition.rightMidfielder, x: 0.85, y: _kAttackingMidY),
      FormationSlot(id: 'st', position: PlayerPosition.striker, x: 0.5, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '3-4-3',
    displayName: '3-4-3',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.25, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.5, y: _kDefenseY),
      FormationSlot(id: 'cb3', position: PlayerPosition.centerBack, x: 0.75, y: _kDefenseY),
      FormationSlot(id: 'lm', position: PlayerPosition.leftMidfielder, x: 0.12, y: _kMidfieldY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.38, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.62, y: _kMidfieldY),
      FormationSlot(id: 'rm', position: PlayerPosition.rightMidfielder, x: 0.88, y: _kMidfieldY),
      FormationSlot(id: 'lw', position: PlayerPosition.leftWinger, x: 0.15, y: _kStrikerY),
      FormationSlot(id: 'st', position: PlayerPosition.striker, x: 0.5, y: _kStrikerY),
      FormationSlot(id: 'rw', position: PlayerPosition.rightWinger, x: 0.85, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '5-3-2',
    displayName: '5-3-2',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.08, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.3, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.5, y: _kDefenseY),
      FormationSlot(id: 'cb3', position: PlayerPosition.centerBack, x: 0.7, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.92, y: _kDefenseY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.3, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.5, y: _kMidfieldY),
      FormationSlot(id: 'cm3', position: PlayerPosition.centralMidfielder, x: 0.7, y: _kMidfieldY),
      FormationSlot(id: 'st1', position: PlayerPosition.striker, x: 0.38, y: _kStrikerY),
      FormationSlot(id: 'st2', position: PlayerPosition.striker, x: 0.62, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '4-1-4-1',
    displayName: '4-1-4-1',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'cdm', position: PlayerPosition.defensiveMidfielder, x: 0.5, y: _kDefensiveMidY),
      FormationSlot(id: 'lm', position: PlayerPosition.leftMidfielder, x: 0.15, y: _kMidfieldY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.38, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.62, y: _kMidfieldY),
      FormationSlot(id: 'rm', position: PlayerPosition.rightMidfielder, x: 0.85, y: _kMidfieldY),
      FormationSlot(id: 'st', position: PlayerPosition.striker, x: 0.5, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '4-4-1-1',
    displayName: '4-4-1-1',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'lm', position: PlayerPosition.leftMidfielder, x: 0.15, y: _kMidfieldY),
      FormationSlot(id: 'cm1', position: PlayerPosition.centralMidfielder, x: 0.38, y: _kMidfieldY),
      FormationSlot(id: 'cm2', position: PlayerPosition.centralMidfielder, x: 0.62, y: _kMidfieldY),
      FormationSlot(id: 'rm', position: PlayerPosition.rightMidfielder, x: 0.85, y: _kMidfieldY),
      FormationSlot(id: 'cam', position: PlayerPosition.attackingMidfielder, x: 0.5, y: _kWingY),
      FormationSlot(id: 'st', position: PlayerPosition.striker, x: 0.5, y: _kStrikerY),
    ],
  ),
  Formation(
    id: '4-2-2-2',
    displayName: '4-2-2-2',
    slots: [
      _kGoalkeeper,
      FormationSlot(id: 'lb', position: PlayerPosition.leftBack, x: 0.15, y: _kDefenseY),
      FormationSlot(id: 'cb1', position: PlayerPosition.centerBack, x: 0.38, y: _kDefenseY),
      FormationSlot(id: 'cb2', position: PlayerPosition.centerBack, x: 0.62, y: _kDefenseY),
      FormationSlot(id: 'rb', position: PlayerPosition.rightBack, x: 0.85, y: _kDefenseY),
      FormationSlot(id: 'cdm1', position: PlayerPosition.defensiveMidfielder, x: 0.35, y: _kDefensiveMidY),
      FormationSlot(id: 'cdm2', position: PlayerPosition.defensiveMidfielder, x: 0.65, y: _kDefensiveMidY),
      FormationSlot(id: 'cam1', position: PlayerPosition.attackingMidfielder, x: 0.35, y: _kAttackingMidY),
      FormationSlot(id: 'cam2', position: PlayerPosition.attackingMidfielder, x: 0.65, y: _kAttackingMidY),
      FormationSlot(id: 'st1', position: PlayerPosition.striker, x: 0.38, y: _kStrikerY),
      FormationSlot(id: 'st2', position: PlayerPosition.striker, x: 0.62, y: _kStrikerY),
    ],
  ),
];

Formation formationById(String id) {
  return kFormations.firstWhere(
    (formation) => formation.id == id,
    orElse: () => kFormations.first,
  );
}
