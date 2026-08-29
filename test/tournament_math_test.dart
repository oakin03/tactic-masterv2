// EN: Unit tests for the Faz 19 online tournament's pure schedule and
//     bracket-sizing/seeding math (lib/features/tournament/domain/
//     tournament_math.dart) — see that file's header for why an
//     independent mirror of the bracket-sizing/seeding half lives here
//     specifically to get automated coverage of error-prone combinatorics
//     that the Worker-side implementation (workers/src/tournament.ts) can
//     only get from `tsc --noEmit` and manual review.
// TR: Faz 19 online turnuvasının saf program ve braket-boyutlandırma/
//     seeding matematiği (lib/features/tournament/domain/
//     tournament_math.dart) için birim testleri — braket-boyutlandırma/
//     seeding yarısının bağımsız bir aynasının özellikle Worker-tarafı
//     uygulamanın (workers/src/tournament.ts) sadece `tsc --noEmit` ve elle
//     incelemeden alabildiği yanlış-anlaşılması-kolay kombinatoriğin
//     otomatik kapsamını almak için burada neden yaşadığı için o dosyanın
//     başlığına bakın.
import 'package:flutter_test/flutter_test.dart';
import 'package:tactic_master/features/tournament/domain/tournament_math.dart';

void main() {
  group('nextPowerOfTwo', () {
    test('0 or 1 registrants still need a 2-slot bracket (one bot opponent)', () {
      expect(nextPowerOfTwo(0), 2);
      expect(nextPowerOfTwo(1), 2);
    });

    test('exact powers of two map to themselves', () {
      expect(nextPowerOfTwo(2), 2);
      expect(nextPowerOfTwo(4), 4);
      expect(nextPowerOfTwo(16), 16);
      expect(nextPowerOfTwo(16384), 16384);
    });

    test('rounds up to the next power of two for non-power-of-two counts', () {
      expect(nextPowerOfTwo(3), 4);
      expect(nextPowerOfTwo(5), 8);
      expect(nextPowerOfTwo(9), 16);
      expect(nextPowerOfTwo(17), 32);
      expect(nextPowerOfTwo(100), 128);
    });

    test('is capped even if the registrant count would exceed the cap', () {
      expect(nextPowerOfTwo(20000, cap: 16384), 16384);
    });
  });

  group('totalTournamentRounds', () {
    test('matches log2 for every power of two up to the max bracket size', () {
      final expectations = {2: 1, 4: 2, 8: 3, 16: 4, 32: 5, 64: 6, 128: 7, 256: 8, 16384: 14};
      for (final entry in expectations.entries) {
        expect(totalTournamentRounds(entry.key), entry.value, reason: 'bracketSize=${entry.key}');
      }
    });
  });

  group('standardSeedOrder', () {
    test('size 2 pairs seed 1 vs seed 2', () {
      expect(standardSeedOrder(2), [1, 2]);
    });

    test('size 4 pairs (1v4) and (2v3)', () {
      expect(standardSeedOrder(4), [1, 4, 2, 3]);
    });

    test('size 8 pairs (1v8)(4v5)(2v7)(3v6) — the standard bracket draw', () {
      expect(standardSeedOrder(8), [1, 8, 4, 5, 2, 7, 3, 6]);
    });

    test('every seed from 1..size appears exactly once', () {
      for (final size in [2, 4, 8, 16, 32, 64]) {
        final order = standardSeedOrder(size);
        expect(order.length, size);
        expect(order.toSet(), Set<int>.from(List.generate(size, (i) => i + 1)));
      }
    });

    test('round-1 partners are always (s, size+1-s) — the property bot-fill relies on', () {
      for (final size in [2, 4, 8, 16, 32, 64, 128]) {
        final order = standardSeedOrder(size);
        for (var i = 0; i < size; i += 2) {
          expect(order[i] + order[i + 1], size + 1, reason: 'size=$size pair at index $i');
        }
      }
    });

    test(
      'no round-1 pair can be bot-vs-bot whenever any bots exist '
      '(bot seeds are always the highest-numbered, i.e. > registrantCount, '
      'and registrantCount is always > size/2 whenever bots exist, so a '
      'bot seed s can only partner with size+1-s <= size/2 < registrantCount, '
      'a real seed)',
      () {
        for (final size in [4, 8, 16, 32, 64]) {
          // EN/TR: Sweep every registrant count that actually produces this
          // bracket size via nextPowerOfTwo, i.e. (size/2, size].
          for (var registrantCount = size ~/ 2 + 1; registrantCount <= size; registrantCount++) {
            expect(nextPowerOfTwo(registrantCount), size);
            final botSeeds = {for (var s = registrantCount + 1; s <= size; s++) s};
            if (botSeeds.isEmpty) continue;

            final order = standardSeedOrder(size);
            for (var i = 0; i < size; i += 2) {
              final aIsBot = botSeeds.contains(order[i]);
              final bIsBot = botSeeds.contains(order[i + 1]);
              expect(
                aIsBot && bIsBot,
                isFalse,
                reason: 'size=$size registrantCount=$registrantCount pair (${order[i]},${order[i + 1]})',
              );
            }
          }
        }
      },
    );
  });

  group('currentCycleSundayStart / mondayEightAmFor / registrationWindowFor', () {
    test('a Monday morning maps back to the Sunday just before it', () {
      // EN/TR: 2026-08-31 is a Monday; 2026-08-30 the Sunday before it
      // (Turkey-local dates — see this function's header for the fixed
      // UTC+3 offset).
      final mondayMorningUtc = DateTime.utc(2026, 8, 31, 6); // 09:00 TR time
      final sunday = currentCycleSundayStart(mondayMorningUtc);
      expect(sunday, DateTime.utc(2026, 8, 29, 21)); // 2026-08-30 00:00 TR = 2026-08-29T21:00Z
    });

    test('a Sunday afternoon maps to that same Sunday', () {
      final sundayAfternoonUtc = DateTime.utc(2026, 8, 30, 12); // 15:00 TR time
      final sunday = currentCycleSundayStart(sundayAfternoonUtc);
      expect(sunday, DateTime.utc(2026, 8, 29, 21));
    });

    test('mondayEightAmFor is exactly 1 day + 8h after the TR-local Sunday midnight', () {
      final sunday = DateTime.utc(2026, 8, 29, 21); // 2026-08-30 00:00 TR
      final monday8am = mondayEightAmFor(sunday);
      expect(monday8am, DateTime.utc(2026, 8, 31, 5)); // 2026-08-31 08:00 TR = 05:00Z
    });

    test('registration window opens at the Sunday anchor and closes 2h before kickoff', () {
      final sunday = DateTime.utc(2026, 8, 29, 21);
      final window = registrationWindowFor(sunday);
      expect(window.opensAt, sunday);
      expect(window.closesAt, DateTime.utc(2026, 8, 31, 3)); // 08:00 TR - 2h = 06:00 TR = 03:00Z

      expect(window.isOpenAt(sunday), isTrue);
      expect(window.isOpenAt(window.closesAt), isFalse);
      expect(window.isOpenAt(window.closesAt.subtract(const Duration(minutes: 1))), isTrue);
      expect(window.isOpenAt(sunday.subtract(const Duration(minutes: 1))), isFalse);
    });
  });

  group('roundScheduleFor', () {
    test('alternates 08:00/20:00 same day, then the next day, for every round', () {
      final monday8am = DateTime.utc(2026, 8, 31, 5); // 08:00 TR
      final schedule = roundScheduleFor(monday8am, 4);
      expect(schedule[0], monday8am);
      expect(schedule[1], monday8am.add(const Duration(hours: 12)));
      expect(schedule[2], monday8am.add(const Duration(days: 1)));
      expect(schedule[3], monday8am.add(const Duration(days: 1, hours: 12)));
    });

    test('a full 14-round (16384-bracket) schedule spans exactly 7 days', () {
      final monday8am = DateTime.utc(2026, 8, 31, 5);
      final schedule = roundScheduleFor(monday8am, 14);
      expect(schedule.length, 14);
      expect(schedule.last, monday8am.add(const Duration(days: 6, hours: 12)));
    });
  });

  group('seasonIdFor', () {
    test('formats the TR-local Sunday date as t-YYYY-MM-DD', () {
      final sunday = DateTime.utc(2026, 8, 29, 21); // 2026-08-30 00:00 TR
      expect(seasonIdFor(sunday), 't-2026-08-30');
    });
  });
}
