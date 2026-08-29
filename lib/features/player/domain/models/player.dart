// EN: Immutable domain model for a squad player, mirroring
//     clubs/{clubId}/players/{playerId} in Firestore (see project plan
//     section 2). Hand-written (not code-generated) rather than using
//     freezed: this project's Dart SDK is newer than the freezed/analyzer
//     toolchain currently supports, so plain immutable classes are used for
//     all domain models until the ecosystem catches up. The career* fields
//     (Faz 12 — player profile overlay) are cumulative counters incremented
//     by SquadRepository.recordCareerStatsForMatch after each match a
//     player's own club plays; they default to 0 so every pre-Faz-12 saved
//     player document (missing these keys) still round-trips cleanly.
// TR: Bir kadro oyuncusu için immutable domain modeli, Firestore'daki
//     clubs/{clubId}/players/{playerId} dokümanını yansıtır (bkz. proje planı
//     bölüm 2). Freezed yerine elle yazılmıştır (kod üretimiyle değil): bu
//     projenin Dart SDK'sı, freezed/analyzer araç zincirinin şu an
//     desteklediğinden daha yeni, bu yüzden ekosistem yetişene kadar tüm
//     domain modelleri için düz immutable sınıflar kullanılıyor. career*
//     alanları (Faz 12 — oyuncu profil overlay'i), bir oyuncunun kendi
//     kulübünün oynadığı her maçtan sonra SquadRepository.
//     recordCareerStatsForMatch tarafından artırılan kümülatif sayaçlardır;
//     varsayılan 0'dır, böylece Faz 12 öncesi kaydedilmiş her oyuncu
//     dokümanı (bu anahtarlar olmadan) sorunsuz gidiş-dönüş yapar.
import 'player_attributes.dart';
import 'player_position.dart';

class Player {
  const Player({
    required this.id,
    required this.name,
    required this.position,
    required this.overallRating,
    required this.age,
    required this.stamina,
    required this.potential,
    required this.level,
    this.acquiredFromPackId,
    this.careerAppearances = 0,
    this.careerGoals = 0,
    this.careerYellowCards = 0,
    this.careerRedCards = 0,
    PlayerAttributes? attributes,
    this.xp = 0,
  }) : attributes = attributes ?? const PlayerAttributes(
          pace: 50,
          shotPower: 50,
          strength: 50,
          heading: 50,
          defending: 50,
          dribbling: 50,
          workRate: 50,
          aggression: 50,
          reflexes: 50,
          positioning: 50,
          saving: 50,
          jumping: 50,
          oneOnOnes: 50,
          longPassing: 50,
          passing: 50,
          stamina: 70,
          injuryRisk: 30,
          heightCm: 180,
        );

  factory Player.fromFirestore(String id, Map<String, dynamic> data) {
    return Player(
      id: id,
      name: data['name'] as String,
      position: PlayerPosition.fromCode(data['position'] as String),
      overallRating: data['overallRating'] as int,
      age: data['age'] as int,
      stamina: data['stamina'] as int,
      potential: data['potential'] as int,
      level: data['level'] as int,
      acquiredFromPackId: data['acquiredFromPackId'] as String?,
      careerAppearances: (data['careerAppearances'] as num?)?.toInt() ?? 0,
      careerGoals: (data['careerGoals'] as num?)?.toInt() ?? 0,
      careerYellowCards: (data['careerYellowCards'] as num?)?.toInt() ?? 0,
      careerRedCards: (data['careerRedCards'] as num?)?.toInt() ?? 0,
      attributes: PlayerAttributes.fromFirestore(data['attributes'] as Map<String, dynamic>?),
      xp: (data['xp'] as num?)?.toInt() ?? 0,
    );
  }

  final String id;
  final String name;
  final PlayerPosition position;
  final int overallRating;
  final int age;
  final int stamina;
  final int potential;
  final int level;
  final String? acquiredFromPackId;
  final int careerAppearances;
  final int careerGoals;
  final int careerYellowCards;
  final int careerRedCards;

  /// EN: Faz 18 — detailed skill attributes (see PlayerAttributes' header).
  /// Defaults to a neutral bundle for any Player constructed without one
  /// (legacy saved players, tests) rather than being nullable everywhere.
  /// TR: Faz 18 — detaylı yetenek özellikleri (bkz. PlayerAttributes'ın
  /// başlığı). Bunsuz oluşturulan herhangi bir Player için (eski kaydedilmiş
  /// oyuncular, testler) her yerde nullable olmak yerine nötr bir pakete
  /// varsayılanlanır.
  final PlayerAttributes attributes;

  /// EN: Faz 18 — accumulated growth experience from match appearances and
  /// training (see player_growth.dart). Crossing [xpPerGrowthCheck] gives a
  /// chance (not a guarantee — "nadiren gelişmeli" per the project owner) to
  /// raise [overallRating] by 1, capped at [potential].
  /// TR: Faz 18 — maç katılımlarından ve antrenmandan biriken gelişim
  /// deneyimi (bkz. player_growth.dart). [xpPerGrowthCheck]'i geçmek,
  /// [overallRating]'i 1 artırma ŞANSI verir (garanti değil — proje sahibine
  /// göre "nadiren gelişmeli"), [potential] ile sınırlı.
  final int xp;

  Map<String, dynamic> toFirestoreMap() => {
        'name': name,
        'position': position.code,
        'overallRating': overallRating,
        'age': age,
        'stamina': stamina,
        'potential': potential,
        'level': level,
        'acquiredFromPackId': acquiredFromPackId,
        'careerAppearances': careerAppearances,
        'careerGoals': careerGoals,
        'careerYellowCards': careerYellowCards,
        'careerRedCards': careerRedCards,
        'attributes': attributes.toFirestoreMap(),
        'xp': xp,
      };

  Player copyWith({
    String? id,
    String? name,
    PlayerPosition? position,
    int? overallRating,
    int? age,
    int? stamina,
    int? potential,
    int? level,
    String? acquiredFromPackId,
    int? careerAppearances,
    int? careerGoals,
    int? careerYellowCards,
    int? careerRedCards,
    PlayerAttributes? attributes,
    int? xp,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      position: position ?? this.position,
      overallRating: overallRating ?? this.overallRating,
      age: age ?? this.age,
      stamina: stamina ?? this.stamina,
      potential: potential ?? this.potential,
      level: level ?? this.level,
      acquiredFromPackId: acquiredFromPackId ?? this.acquiredFromPackId,
      careerAppearances: careerAppearances ?? this.careerAppearances,
      careerGoals: careerGoals ?? this.careerGoals,
      careerYellowCards: careerYellowCards ?? this.careerYellowCards,
      careerRedCards: careerRedCards ?? this.careerRedCards,
      attributes: attributes ?? this.attributes,
      xp: xp ?? this.xp,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Player &&
        other.id == id &&
        other.name == name &&
        other.position == position &&
        other.overallRating == overallRating &&
        other.age == age &&
        other.stamina == stamina &&
        other.potential == potential &&
        other.level == level &&
        other.acquiredFromPackId == acquiredFromPackId &&
        other.careerAppearances == careerAppearances &&
        other.careerGoals == careerGoals &&
        other.careerYellowCards == careerYellowCards &&
        other.careerRedCards == careerRedCards &&
        other.xp == xp;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        position,
        overallRating,
        age,
        stamina,
        potential,
        level,
        acquiredFromPackId,
        careerAppearances,
        careerGoals,
        Object.hash(careerYellowCards, careerRedCards, xp),
      );

  @override
  String toString() =>
      'Player(id: $id, name: $name, position: ${position.code}, '
      'overallRating: $overallRating)';
}
