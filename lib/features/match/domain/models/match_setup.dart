// EN: Transient (never persisted) bundle of everything the live match
//     screen needs to run a simulation — passed via GoRouter's `extra` from
//     PreMatchScreen rather than being fetched from Firestore, since a
//     match-in-progress has no document of its own yet (only the final
//     MatchResult gets saved, once the match ends).
// TR: Canlı maç ekranının bir simülasyonu çalıştırmak için ihtiyaç duyduğu
//     her şeyin geçici (asla kaydedilmeyen) paketi — Firestore'dan
//     çekilmek yerine PreMatchScreen'den GoRouter'ın `extra`'sı üzerinden
//     geçirilir, çünkü devam eden bir maçın henüz kendine ait bir dokümanı
//     yoktur (sadece maç bittiğinde nihai MatchResult kaydedilir).
import '../../../club/domain/models/league_type.dart';
import '../../../player/domain/models/player.dart';
import '../../../tactics/domain/models/lineup.dart';

class MatchSetup {
  const MatchSetup({
    required this.clubId,
    required this.clubName,
    required this.leagueType,
    required this.leagueLevel,
    required this.homeStartingXI,
    required this.awayStartingXI,
    required this.opponentName,
    required this.round,
    required this.lineup,
    required this.squad,
    this.isPlayerHomeVenue = true,
    this.skipAnimation = false,
  });

  final String clubId;
  final String clubName;
  final LeagueType leagueType;
  final int leagueLevel;
  final List<Player> homeStartingXI;
  final List<Player> awayStartingXI;
  final String opponentName;

  /// EN: The confirmed Lineup used to build [homeStartingXI], and the club's
  /// full squad it was drawn from (Faz 12 — needed by the live match
  /// screen's read-only pitch, its player-tap profile overlay, and the
  /// mid-match tactics bottom sheet, which shows the XI + bench from these
  /// rather than re-fetching Firestore mid-match).
  /// TR: [homeStartingXI]'yi oluşturmak için kullanılan onaylanmış Lineup ve
  /// bunun çekildiği kulübün tam kadrosu (Faz 12 — canlı maç ekranının salt
  /// okunur sahası, oyuncuya-dokunma profil overlay'i ve maç ortasında
  /// Firestore'u yeniden çekmek yerine bunlardan ilk 11 + yedeği gösteren
  /// maç içi taktik alt sayfası tarafından gerekli).
  final Lineup lineup;
  final List<Player> squad;

  /// EN: Which round (1-30) of the club's current LeagueSeason this match
  /// fulfills (Faz 11 — opponents now come from a real fixed schedule, not
  /// a freshly-rolled random name each visit).
  /// TR: Bu maçın kulübün mevcut LeagueSeason'ının hangi turunu (1-30)
  /// yerine getirdiği (Faz 11 — rakipler artık her ziyarette yeniden
  /// yuvarlanan rastgele bir isim yerine gerçek, sabit bir fikstürden
  /// geliyor).
  final int round;

  /// EN: True if the player's club is the literal home team for this
  /// fixture (per the season schedule) — only affects which side's
  /// strength gets the match engine's home-advantage bonus; [homeScore] in
  /// the resulting MatchResult always means the player regardless (see
  /// MatchEngine.simulate's header comment for why).
  /// TR: Oyuncunun kulübü bu fikstür için (sezon fikstürüne göre) gerçek ev
  /// sahibi takımsa true — sadece hangi tarafın gücünün maç motorunun ev
  /// sahibi avantajı bonusunu aldığını etkiler; sonuçtaki MatchResult'ta
  /// [homeScore] her durumda oyuncu anlamına gelir (nedeni için
  /// MatchEngine.simulate'in başlık yorumuna bakın).
  final bool isPlayerHomeVenue;

  /// EN: When true, the live match screen skips the minute-by-minute
  /// playback and jumps straight to full time (project doc section 2.5).
  /// TR: True olduğunda, canlı maç ekranı dakika dakika oynatmayı atlar ve
  /// doğrudan maç sonuna geçer (proje dokümanı bölüm 2.5).
  final bool skipAnimation;

  MatchSetup copyWith({bool? skipAnimation}) {
    return MatchSetup(
      clubId: clubId,
      clubName: clubName,
      leagueType: leagueType,
      leagueLevel: leagueLevel,
      homeStartingXI: homeStartingXI,
      awayStartingXI: awayStartingXI,
      opponentName: opponentName,
      round: round,
      lineup: lineup,
      squad: squad,
      isPlayerHomeVenue: isPlayerHomeVenue,
      skipAnimation: skipAnimation ?? this.skipAnimation,
    );
  }
}
