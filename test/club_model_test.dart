// EN: Unit tests for the Club domain model's Firestore mapping and the
//     LeagueType code mapping.
// TR: Club domain modelinin Firestore eşlemesi ve LeagueType kod eşlemesi
//     için birim testleri.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/club/domain/models/club.dart';
import 'package:tactic_master/features/club/domain/models/league_type.dart';

void main() {
  group('LeagueType', () {
    test('fromCode resolves every declared league type by its code', () {
      for (final type in LeagueType.values) {
        expect(LeagueType.fromCode(type.code), type);
      }
    });

    test('fromCode throws on an unknown code', () {
      expect(() => LeagueType.fromCode('diamond'), throwsArgumentError);
    });
  });

  group('Club.fromFirestore', () {
    test('parses the nested currentLeague map', () {
      final club = Club.fromFirestore('uid-1', {
        'name': 'Galatasaray',
        'currentLeague': {'type': 'bronze', 'level': 5},
      });

      expect(club.id, 'uid-1');
      expect(club.name, 'Galatasaray');
      expect(club.leagueType, LeagueType.bronze);
      expect(club.leagueLevel, 5);
    });
  });
}
