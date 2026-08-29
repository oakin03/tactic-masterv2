// EN: Unit tests for the Lineup domain model's editing logic — the initial
//     auto-assignment heuristic, slot swapping, bench/assign transitions and
//     formation switching (project doc section 2.1's drag-and-drop editing).
// TR: Lineup domain modelinin düzenleme mantığı için birim testleri —
//     başlangıç otomatik atama sezgisel yöntemi, slot takası, yedek/atama
//     geçişleri ve formasyon değiştirme (proje dokümanı bölüm 2.1'in
//     sürükle-bırak düzenlemesi).
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/player/domain/models/player.dart';
import 'package:tactic_master/features/player/domain/models/player_position.dart';
import 'package:tactic_master/features/tactics/domain/models/auto_substitution_mode.dart';
import 'package:tactic_master/features/tactics/domain/models/formation.dart';
import 'package:tactic_master/features/tactics/domain/models/lineup.dart';

Player _player(String id, PlayerPosition position, int rating) {
  return Player(
    id: id,
    name: 'Player $id',
    position: position,
    overallRating: rating,
    age: 24,
    stamina: 70,
    potential: rating,
    level: 1,
  );
}

void main() {
  final formation433 = formationById('4-3-3');
  final formation442 = formationById('4-4-2');

  group('Lineup.initial', () {
    test('fills every slot with the highest-rated matching-position player',
        () {
      final squad = [
        _player('gk1', PlayerPosition.goalkeeper, 60),
        _player('gk2', PlayerPosition.goalkeeper, 70),
        _player('cb1', PlayerPosition.centerBack, 65),
        _player('cb2', PlayerPosition.centerBack, 68),
        _player('lb1', PlayerPosition.leftBack, 62),
        _player('rb1', PlayerPosition.rightBack, 63),
        _player('cdm1', PlayerPosition.defensiveMidfielder, 64),
        _player('cm1', PlayerPosition.centralMidfielder, 61),
        _player('cm2', PlayerPosition.centralMidfielder, 66),
        _player('lw1', PlayerPosition.leftWinger, 67),
        _player('rw1', PlayerPosition.rightWinger, 69),
        _player('st1', PlayerPosition.striker, 71),
      ];

      final lineup = Lineup.initial(formation433, squad);

      // EN: The higher-rated of the two goalkeepers should start.
      // TR: İki kaleciden ratingi daha yüksek olan ilk 11'de olmalı.
      expect(lineup.playerIdAt('gk'), 'gk2');
      expect(lineup.playerIdAt('st'), 'st1');
      expect(lineup.slotAssignments.length, formation433.slots.length);
    });

    test('falls back to same-category player when exact position is missing',
        () {
      final squad = [
        _player('gk1', PlayerPosition.goalkeeper, 60),
        _player('cam1', PlayerPosition.attackingMidfielder, 70),
      ];

      // 4-3-3 has no CAM slot, but does have CM slots — attacking
      // midfielder should be usable as a fallback for a midfield slot.
      final lineup = Lineup.initial(formation433, squad);

      expect(lineup.slotAssignments.values, contains('cam1'));
    });
  });

  group('Lineup.withSwappedSlots', () {
    test('swaps two occupied slots', () {
      const lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'gk': 'p1', 'st': 'p2'},
        benchPlayerIds: [],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final swapped = lineup.withSwappedSlots('gk', 'st');

      expect(swapped.playerIdAt('gk'), 'p2');
      expect(swapped.playerIdAt('st'), 'p1');
    });

    test('moving into an empty slot leaves the source slot empty', () {
      const lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'gk': 'p1'},
        benchPlayerIds: [],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final moved = lineup.withSwappedSlots('gk', 'st');

      expect(moved.playerIdAt('gk'), isNull);
      expect(moved.playerIdAt('st'), 'p1');
    });
  });

  group('Lineup.withPlayerAssignedToSlot', () {
    test('bringing on a bench player benches the slot\'s previous occupant',
        () {
      const lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'st': 'starter'},
        benchPlayerIds: [],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final updated = lineup.withPlayerAssignedToSlot('benchPlayer', 'st');

      expect(updated.playerIdAt('st'), 'benchPlayer');
      expect(updated.slotIdOf('starter'), isNull);
    });
  });

  group('Lineup.withFormation', () {
    test('keeps a player in the XI even without an exact position match in the new formation',
        () {
      final squad = [_player('cdm1', PlayerPosition.defensiveMidfielder, 65)];
      final lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'cdm': 'cdm1'},
        benchPlayerIds: [],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      // EN: 4-4-2 has no CDM slot, so this player has no exact or
      //     same-category match — withFormation still places them somewhere
      //     rather than silently dropping them from the XI (the "wrong
      //     position" warning is what flags the mismatch to the user).
      // TR: 4-4-2'de CDM slotu yok, bu yüzden bu oyuncunun ne tam ne de aynı
      //     kategori eşleşmesi var — withFormation yine de onu ilk 11'den
      //     sessizce düşürmek yerine bir yere yerleştirir (kullanıcıya
      //     uyumsuzluğu bildiren şey "yanlış pozisyon" uyarısıdır).
      final result = lineup.withFormation(formation442, squad);

      expect(result.formationId, '4-4-2');
      expect(result.slotAssignments.values, contains('cdm1'));
    });

    test('does not duplicate a player into two slots', () {
      final squad = [
        _player('cb1', PlayerPosition.centerBack, 65),
        _player('cb2', PlayerPosition.centerBack, 60),
      ];
      final lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'cb1': 'cb1', 'cb2': 'cb2'},
        benchPlayerIds: [],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final result = lineup.withFormation(formation442, squad);
      final values = result.slotAssignments.values.toList();

      expect(values.toSet().length, values.length);
    });
  });

  group('Lineup.initial bench/reserve split', () {
    test('seeds the bench with the next benchSlotCount highest-rated leftovers',
        () {
      final squad = [
        for (var i = 0; i < 25; i++)
          _player('p$i', PlayerPosition.centralMidfielder, 90 - i),
      ];

      final lineup = Lineup.initial(formation433, squad);

      expect(lineup.benchPlayerIds.length, benchSlotCount);
      // EN/TR: 11 starters + 10 bench = 21; players 21-24 (0-indexed) are
      // the lowest-rated and should land in reserve.
      for (var i = 21; i < 25; i++) {
        expect(lineup.isInReserve('p$i'), isTrue);
      }
    });
  });

  group('Lineup.withPlayerMovedToBench', () {
    test('evicts the lowest-priority bench player once already at benchSlotCount',
        () {
      final full = List.generate(benchSlotCount, (i) => 'bench$i');
      final lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: const {},
        benchPlayerIds: full,
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final updated = lineup.withPlayerMovedToBench('newPlayer', atIndex: 0);

      expect(updated.benchPlayerIds.length, benchSlotCount);
      expect(updated.benchPlayerIds.first, 'newPlayer');
      expect(updated.benchPlayerIds.contains('bench${benchSlotCount - 1}'), isFalse);
      expect(updated.isInReserve('bench${benchSlotCount - 1}'), isTrue);
    });
  });

  group('Lineup.withPlayerMovedToReserve', () {
    test('removes a player from both the XI and the bench', () {
      const lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'st': 'starter'},
        benchPlayerIds: ['benchGuy'],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final updated = lineup.withPlayerMovedToReserve('starter');

      expect(updated.isInReserve('starter'), isTrue);
      expect(updated.benchPlayerIds, ['benchGuy']);
    });
  });

  group('Lineup.withBenchFilledIfEmpty', () {
    test('seeds the bench from unassigned squad players when currently empty',
        () {
      final squad = [
        _player('st1', PlayerPosition.striker, 80),
        _player('sub1', PlayerPosition.striker, 70),
        _player('sub2', PlayerPosition.striker, 60),
      ];
      const lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {'st': 'st1'},
        benchPlayerIds: [],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final filled = lineup.withBenchFilledIfEmpty(squad);

      expect(filled.benchPlayerIds, ['sub1', 'sub2']);
    });

    test('does nothing when the bench already has an explicit (even partial) list',
        () {
      const lineup = Lineup(
        formationId: '4-3-3',
        slotAssignments: {},
        benchPlayerIds: ['already-there'],
        autoSubstitution: AutoSubstitutionMode.none,
      );

      final result = lineup.withBenchFilledIfEmpty(const []);

      expect(result.benchPlayerIds, ['already-there']);
    });
  });
}
