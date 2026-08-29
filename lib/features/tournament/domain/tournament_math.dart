// EN: Faz 19 — pure math for the online tournament's schedule and bracket
//     shape, with NO Firestore/network dependency, so it's cheaply unit-
//     tested (see test/tournament_math_test.dart) and usable by the UI
//     before any season document even exists (e.g. "registration reopens
//     in Xh Ym" needs nothing but the current wall clock).
//
//     TWO independent implementations exist of this algorithm: this one
//     (used by the client for schedule display, and — see the bracket-
//     sizing/seeding section below — kept here mainly so this error-prone
//     combinatorics gets real `flutter test` coverage) and
//     workers/src/tournament.ts's (the actual, server-authoritative one
//     that generates and resolves the real bracket). They are DELIBERATELY
//     NOT shared code — this project's Dart client and TypeScript Worker
//     can't share a source file, and per this project's established
//     convention (see onlineMatchEngine.ts's header) two independently-
//     written engines with "the same placeholder shape" are fine as long
//     as each is documented. Concretely: the schedule functions
//     (currentCycleSundayStart/mondayEightAmFor/registrationWindowFor/
//     roundScheduleFor/seasonIdFor) ARE genuinely exercised by the
//     tournament screen (registration countdowns, "next match at" times).
//     The bracket-sizing/seeding functions (nextPowerOfTwo/totalRounds/
//     standardSeedOrder) are NOT called by any client code path today — the
//     client never needs to compute a full bracket, only display its own
//     match — they exist here purely so this exact math, which the project
//     brief specifically calls out as "easy to get subtly wrong (off-by-one
//     round counts, odd registrant counts)", has automated test coverage
//     given this project has no JS/TS test runner set up for the Worker
//     side (see test/online_match_repository_test.dart's header for that
//     established precedent). If this algorithm ever changes, BOTH copies
//     need updating by hand — flagged clearly here and in
//     workers/src/tournament.ts's header rather than left as a silent trap.
// TR: Faz 19 — online turnuvanın programı ve braket şekli için, HİÇBİR
//     Firestore/ağ bağımlılığı olmayan saf matematik, bu yüzden ucuza birim
//     testi yapılabilir (bkz. test/tournament_math_test.dart) ve herhangi
//     bir sezon dokümanı var olmadan önce bile UI tarafından kullanılabilir
//     (örn. "kayıtlar Xs Ydk sonra yeniden açılıyor" mevcut gerçek zaman
//     dışında hiçbir şeye ihtiyaç duymaz).
//
//     Bu algoritmanın İKİ bağımsız uygulaması var: bu (client tarafından
//     program görüntüleme için kullanılan, ve — aşağıdaki braket-
//     boyutlandırma/seeding bölümüne bakın — esasen bu yanlış anlaşılması
//     kolay kombinatoriğin gerçek `flutter test` kapsamı alması için burada
//     tutulan) ve workers/src/tournament.ts'inki (gerçek braket'i üreten ve
//     çözen, gerçek server-authoritative olan). Bunlar BİLEREK paylaşılan
//     kod DEĞİL — bu projenin Dart client'ı ve TypeScript Worker'ı bir
//     kaynak dosyayı paylaşamaz, ve bu projenin yerleşik geleneğine göre
//     (bkz. onlineMatchEngine.ts'in başlığı) "aynı yer tutucu şekli"ne
//     sahip iki bağımsız yazılmış motor, her biri belgelendiği sürece
//     sorun değil. Somut olarak: program fonksiyonları
//     (currentCycleSundayStart/mondayEightAmFor/registrationWindowFor/
//     roundScheduleFor/seasonIdFor) turnuva ekranı tarafından gerçekten
//     kullanılır (kayıt geri sayımları, "sonraki maç saat" zamanları).
//     Braket-boyutlandırma/seeding fonksiyonları (nextPowerOfTwo/
//     totalRounds/standardSeedOrder) bugün hiçbir client kod yolu
//     tarafından çağrılmaz — client'ın tam bir braket hesaplamaya hiç
//     ihtiyacı yok, sadece kendi maçını gösterir — bunlar burada sadece
//     proje brief'inin özellikle "yanlış anlaşılması kolay (off-by-one tur
//     sayıları, tek sayı kayıt sayıları)" dediği bu tam matematiğin, bu
//     projenin Worker tarafı için kurulmuş bir JS/TS test çalıştırıcısı
//     olmadığından (bu yerleşik emsal için
//     test/online_match_repository_test.dart'ın başlığına bakın) otomatik
//     test kapsamına sahip olması için var. Bu algoritma bir gün
//     değişirse, HER İKİ kopya da elle güncellenmeli — burada ve
//     workers/src/tournament.ts'in başlığında sessiz bir tuzak olarak
//     bırakılmak yerine açıkça bayraklandı.

/// EN: Hard cap from the project owner's spec (2^14). MUST stay in sync
/// with workers/src/tournament.ts's MAX_BRACKET_SIZE — that file's own
/// header explains why this can be the spec's literal 16384 rather than a
/// smaller single-commit-derived number: bracket generation and round
/// resolution both write in chunks now, not one all-at-once commit.
/// TR: Proje sahibinin talimatından sabit tavan (2^14).
/// workers/src/tournament.ts'in MAX_BRACKET_SIZE'ıyla senkron KALMALI — o
/// dosyanın kendi başlığı, bunun neden tek-commit'ten türetilmiş daha küçük
/// bir sayı yerine talimatın literal 16384'ü olabildiğini açıklıyor: braket
/// üretimi ve tur çözme artık ikisi de tek seferlik bir commit yerine
/// chunk'larla yazıyor.
const kMaxTournamentBracketSize = 16384;

const kRegistrationCloseBuffer = Duration(hours: 2);

/// EN: Turkey is a fixed UTC+3 offset with no DST since 2016 — see
/// workers/src/tournament.ts's identical constant for why a plain fixed
/// offset (rather than a real timezone database, unavailable on the Worker
/// side anyway) is correct and deliberately used on both sides.
/// TR: Türkiye 2016'dan beri DST'siz sabit bir UTC+3 ofseti — düz bir sabit
/// ofsetin (zaten Worker tarafında mevcut olmayan gerçek bir zaman dilimi
/// veritabanı yerine) neden doğru olduğu ve bilerek her iki tarafta da
/// kullanıldığı için workers/src/tournament.ts'in aynı sabitine bakın.
const kTournamentTimeZoneOffset = Duration(hours: 3);

DateTime _trWallClock(DateTime instant) => instant.toUtc().add(kTournamentTimeZoneOffset);
DateTime _fromTrWallClock(DateTime wallClock) => wallClock.subtract(kTournamentTimeZoneOffset);

/// EN: The most recent Sunday 00:00 Turkey-time at or before [now],
/// returned as the actual UTC instant it corresponds to — the registration-
/// window anchor for the cycle [now] falls in.
/// TR: [now]'da ya da öncesinde, Türkiye saatiyle en son Pazar 00:00,
/// karşılık geldiği gerçek UTC anı olarak döner — [now]'un içine düştüğü
/// döngü için kayıt-penceresi çapası.
DateTime currentCycleSundayStart(DateTime now) {
  final wall = _trWallClock(now);
  final daysSinceSunday = wall.weekday % 7; // DateTime.weekday: Mon=1..Sun=7 -> Sunday becomes 0
  final sundayWall = DateTime.utc(wall.year, wall.month, wall.day - daysSinceSunday);
  return _fromTrWallClock(sundayWall);
}

/// EN: Monday 08:00 Turkey-time the day after [sundayStart].
/// TR: [sundayStart]'tan bir gün sonraki Pazartesi 08:00, Türkiye saati.
DateTime mondayEightAmFor(DateTime sundayStart) {
  final wall = _trWallClock(sundayStart);
  final mondayWall = DateTime.utc(wall.year, wall.month, wall.day + 1, 8);
  return _fromTrWallClock(mondayWall);
}

class TournamentRegistrationWindow {
  const TournamentRegistrationWindow({required this.opensAt, required this.closesAt});
  final DateTime opensAt;
  final DateTime closesAt;

  bool isOpenAt(DateTime now) => !now.isBefore(opensAt) && now.isBefore(closesAt);
}

/// EN: Registration opens at [sundayStart] itself and closes 2 hours before
/// the first match (Monday 08:00) — project owner spec: "maçlardan 2 saat
/// önce kayıtlar kapanacak."
/// TR: Kayıtlar [sundayStart]'ın kendisinde açılır ve ilk maçtan (Pazartesi
/// 08:00) 2 saat önce kapanır — proje sahibi talimatı: "maçlardan 2 saat
/// önce kayıtlar kapanacak."
TournamentRegistrationWindow registrationWindowFor(DateTime sundayStart) {
  final closesAt = mondayEightAmFor(sundayStart).subtract(kRegistrationCloseBuffer);
  return TournamentRegistrationWindow(opensAt: sundayStart, closesAt: closesAt);
}

/// EN: [rounds]-length list of kickoff times starting at [mondayEightAm]
/// itself (round 1), then 20:00 the same day (round 2), then 08:00/20:00 on
/// each following day — the project owner's "günde 2 maç" cadence.
/// TR: [mondayEightAm]'ın kendisinden başlayan (1. tur), sonra aynı gün
/// 20:00 (2. tur), sonra her sonraki günde 08:00/20:00 olan
/// [rounds]-uzunluğunda kickoff zamanları listesi — proje sahibinin
/// "günde 2 maç" ritmi.
List<DateTime> roundScheduleFor(DateTime mondayEightAm, int rounds) {
  return [
    for (var r = 0; r < rounds; r++)
      mondayEightAm.add(Duration(days: r ~/ 2, hours: r.isOdd ? 12 : 0)),
  ];
}

/// EN: Deterministic season id from its Sunday anchor (Turkey-local date) —
/// mirrors workers/src/tournament.ts's seasonIdForSunday exactly (same
/// format, `t-YYYY-MM-DD`) so a client can compute the id of "this week's
/// season" itself without an extra round trip, e.g. to build the
/// registrations subcollection path it needs to read its own registration
/// doc from.
/// TR: Pazar çapasından (Türkiye-yerel tarih) deterministik sezon id'si —
/// workers/src/tournament.ts'in seasonIdForSunday'ini birebir yansıtır
/// (aynı format, `t-YYYY-MM-DD`) böylece bir client "bu haftanın
/// sezonu"nun id'sini kendi kayıt dokümanını okumak için ihtiyaç duyduğu
/// registrations alt koleksiyon yolunu oluşturmak üzere fazladan bir
/// gidiş-dönüş olmadan kendisi hesaplayabilir.
String seasonIdFor(DateTime sundayStart) {
  final wall = _trWallClock(sundayStart);
  String pad2(int n) => n.toString().padLeft(2, '0');
  return 't-${wall.year}-${pad2(wall.month)}-${pad2(wall.day)}';
}

// ---------------------------------------------------------------------
// Bracket-sizing / seeding math — NOT called by any client code path
// today, kept purely for test coverage of this error-prone combinatorics.
// See this file's header for the full rationale.
// ---------------------------------------------------------------------

/// EN: Smallest power of two that fits [n] real registrants, minimum 2 (a
/// single registrant still needs one bot opponent to form a match) and
/// capped at [cap]. Mirrors workers/src/tournament.ts's nextPowerOfTwo.
/// TR: [n] gerçek kaydı sığdıran en küçük 2'nin kuvveti, minimum 2 (tek bir
/// kayıt bile bir maç oluşturmak için bir bot rakibe ihtiyaç duyar) ve
/// [cap] ile sınırlı. workers/src/tournament.ts'in nextPowerOfTwo'sunu
/// yansıtır.
int nextPowerOfTwo(int n, {int cap = kMaxTournamentBracketSize}) {
  if (n <= 1) return 2;
  var p = 2;
  while (p < n) {
    p *= 2;
  }
  return p < cap ? p : cap;
}

/// EN: log2(bracketSize) via integer halving. Mirrors
/// workers/src/tournament.ts's totalRounds.
/// TR: Tam sayı yarılama ile log2(bracketSize). workers/src/tournament.ts'in
/// totalRounds'unu yansıtır.
int totalTournamentRounds(int bracketSize) {
  var rounds = 0;
  var size = bracketSize;
  while (size > 1) {
    size = size ~/ 2;
    rounds++;
  }
  return rounds;
}

/// EN: The standard single-elimination seeding order — see
/// workers/src/tournament.ts's standardSeedOrder for the full derivation
/// and the no-bot-vs-bot proof sketch this mirrors exactly.
/// TR: Standart tek-eleme seeding sırası — tam türetme ve bunun birebir
/// yansıttığı bot-vs-bot-olmama kanıt taslağı için
/// workers/src/tournament.ts'in standardSeedOrder'ına bakın.
List<int> standardSeedOrder(int size) {
  var seeds = <int>[1];
  while (seeds.length < size) {
    final m = seeds.length * 2;
    seeds = [
      for (final s in seeds) ...[s, m + 1 - s],
    ];
  }
  return seeds;
}
