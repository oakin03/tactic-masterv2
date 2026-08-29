// EN: Pure double round-robin scheduling (Faz 11 user feedback — "her
//     takımla 2 maç, biri ev biri deplasman", 16-team league, 30 total
//     rounds). Standard "circle method": fix team 0, rotate the rest by one
//     position each round to generate a single round-robin (every team
//     plays every other exactly once, N-1 rounds for N teams), then mirror
//     it with home/away swapped for the second leg. Kept separate from any
//     Firestore/repository code so it's trivially unit-testable — no
//     randomness here at all, this is deterministic given the team order.
// TR: Saf çift devreli round-robin fikstür üretimi (Faz 11 kullanıcı geri
//     bildirimi — "her takımla 2 maç, biri ev biri deplasman", 16 takımlı
//     lig, toplam 30 tur). Standart "çember yöntemi": takım 0'ı sabitle,
//     her turda geri kalanları bir pozisyon döndürerek tek devreli bir
//     round-robin üret (her takım diğer her takımla tam bir kez oynar, N
//     takım için N-1 tur), sonra ev/deplasman değiştirilmiş ikinci devreyle
//     bunu yansıt. Herhangi bir Firestore/repository kodundan ayrı tutulur,
//     böylece kolayca birim testi yazılabilir — burada hiç rastgelelik yok,
//     takım sırası verildiğinde tamamen deterministiktir.
class RoundRobinFixture {
  const RoundRobinFixture({required this.home, required this.away});

  final String home;
  final String away;
}

/// EN: [teams] must have an even length (Faz 11 uses exactly 16). Returns
/// 2*(teams.length - 1) rounds, each with teams.length/2 fixtures, such
/// that every team plays every other team exactly twice — once at home,
/// once away.
/// TR: [teams] çift uzunlukta olmalı (Faz 11 tam olarak 16 kullanır).
/// 2*(teams.length - 1) tur döner, her biri teams.length/2 fikstürle,
/// böylece her takım diğer her takımla tam iki kez oynar — biri evinde,
/// biri deplasmanda.
List<List<RoundRobinFixture>> generateDoubleRoundRobin(List<String> teams) {
  final n = teams.length;
  assert(n.isEven && n >= 2, 'generateDoubleRoundRobin requires an even team count >= 2');

  final rotating = List<String>.from(teams);
  final firstLeg = <List<RoundRobinFixture>>[];

  for (var round = 0; round < n - 1; round++) {
    final fixtures = <RoundRobinFixture>[];
    for (var i = 0; i < n ~/ 2; i++) {
      final teamA = rotating[i];
      final teamB = rotating[n - 1 - i];
      // EN/TR: Alternate which side is "home" by round parity so the fixed
      // team (index 0) doesn't play every single-leg round at home.
      fixtures.add(
        round.isOdd
            ? RoundRobinFixture(home: teamB, away: teamA)
            : RoundRobinFixture(home: teamA, away: teamB),
      );
    }
    firstLeg.add(fixtures);

    // EN/TR: Rotate all but the fixed first team by one position.
    final last = rotating.removeLast();
    rotating.insert(1, last);
  }

  final secondLeg = firstLeg
      .map((round) => round.map((f) => RoundRobinFixture(home: f.away, away: f.home)).toList())
      .toList();

  return [...firstLeg, ...secondLeg];
}
