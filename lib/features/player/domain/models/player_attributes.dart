// EN: A player's detailed skill attributes (Faz 18, project owner spec:
//     "her oyuncunun özellikleri olmalı"). One flat class holds every
//     attribute for every player regardless of position — a goalkeeper still
//     has a `shotPower` field, a striker still has a `reflexes` field — but
//     only the attributes relevant to a player's own [PlayerPosition]
//     category are meaningfully generated/used (see
//     player_attribute_generator.dart); the rest are filled with low,
//     unused placeholder values. This keeps the Firestore schema and the
//     match engine's per-attribute lookups simple (no nullable fields, no
//     sealed-class-per-position machinery), matching this project's
//     hand-written-model convention (see Player's own header for why
//     freezed/codegen isn't used).
//     All attributes are 0-100 EXCEPT [heightCm], which the project owner
//     explicitly called out as a physical measurement rather than a 0-100
//     skill ("Boy, diğerleri gibi 0-100 oyuncu özelliği değil, fiziksel
//     değer olarak tutulacaktı").
// TR: Bir oyuncunun detaylı yetenek özellikleri (Faz 18, proje sahibi
//     talimatı: "her oyuncunun özellikleri olmalı"). Mevkiden bağımsız,
//     her oyuncu için tüm özellikleri tutan tek düz bir sınıf — bir
//     kalecinin bile bir `shotPower` alanı vardır, bir forvetin bile bir
//     `reflexes` alanı vardır — ama sadece oyuncunun kendi
//     [PlayerPosition] kategorisiyle alakalı özellikler anlamlı şekilde
//     üretilir/kullanılır (bkz. player_attribute_generator.dart); geri
//     kalanlar düşük, kullanılmayan yer tutucu değerlerle doldurulur. Bu,
//     Firestore şemasını ve maç motorunun özellik-bazlı erişimlerini basit
//     tutar (nullable alan yok, mevki-başına sealed-class makinesi yok),
//     bu projenin elle yazılmış model geleneğiyle uyumlu (freezed/codegen
//     kullanılmamasının nedeni için Player'ın kendi başlığına bakın).
//     [heightCm] hariç tüm özellikler 0-100'dür — proje sahibi bunu açıkça
//     diğerleri gibi 0-100 bir yetenek değil, fiziksel bir ölçüm olarak
//     belirtti ("Boy, diğerleri gibi 0-100 oyuncu özelliği değil, fiziksel
//     değer olarak tutulacaktı").
class PlayerAttributes {
  const PlayerAttributes({
    // EN/TR: Outfield-relevant.
    required this.pace,
    required this.shotPower,
    required this.strength,
    required this.heading,
    required this.defending,
    required this.dribbling,
    required this.workRate,
    required this.aggression,
    // EN/TR: Goalkeeper-relevant.
    required this.reflexes,
    required this.positioning,
    required this.saving,
    required this.jumping,
    required this.oneOnOnes,
    required this.longPassing,
    // EN/TR: Shared by every position.
    required this.passing,
    required this.stamina,
    required this.injuryRisk,
    required this.heightCm,
  });

  /// EN: A reasonable, position-neutral default — used only as a fallback
  /// for legacy players saved before Faz 18 (see [Player.fromFirestore]).
  /// TR: Makul, mevkiden bağımsız bir varsayılan — sadece Faz 18'den önce
  /// kaydedilmiş eski oyuncular için bir geri dönüş olarak kullanılır (bkz.
  /// [Player.fromFirestore]).
  factory PlayerAttributes.fallback() => const PlayerAttributes(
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

  factory PlayerAttributes.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return PlayerAttributes.fallback();
    int read(String key, int fallback) => (data[key] as num?)?.toInt() ?? fallback;
    final fallback = PlayerAttributes.fallback();
    return PlayerAttributes(
      pace: read('pace', fallback.pace),
      shotPower: read('shotPower', fallback.shotPower),
      strength: read('strength', fallback.strength),
      heading: read('heading', fallback.heading),
      defending: read('defending', fallback.defending),
      dribbling: read('dribbling', fallback.dribbling),
      workRate: read('workRate', fallback.workRate),
      aggression: read('aggression', fallback.aggression),
      reflexes: read('reflexes', fallback.reflexes),
      positioning: read('positioning', fallback.positioning),
      saving: read('saving', fallback.saving),
      jumping: read('jumping', fallback.jumping),
      oneOnOnes: read('oneOnOnes', fallback.oneOnOnes),
      longPassing: read('longPassing', fallback.longPassing),
      passing: read('passing', fallback.passing),
      stamina: read('stamina', fallback.stamina),
      injuryRisk: read('injuryRisk', fallback.injuryRisk),
      heightCm: read('heightCm', fallback.heightCm),
    );
  }

  final int pace;
  final int shotPower;
  final int strength;
  final int heading;
  final int defending;
  final int dribbling;
  final int workRate;
  final int aggression;

  final int reflexes;
  final int positioning;
  final int saving;
  final int jumping;
  final int oneOnOnes;
  final int longPassing;

  final int passing;
  final int stamina;
  final int injuryRisk;
  final int heightCm;

  Map<String, dynamic> toFirestoreMap() => {
        'pace': pace,
        'shotPower': shotPower,
        'strength': strength,
        'heading': heading,
        'defending': defending,
        'dribbling': dribbling,
        'workRate': workRate,
        'aggression': aggression,
        'reflexes': reflexes,
        'positioning': positioning,
        'saving': saving,
        'jumping': jumping,
        'oneOnOnes': oneOnOnes,
        'longPassing': longPassing,
        'passing': passing,
        'stamina': stamina,
        'injuryRisk': injuryRisk,
        'heightCm': heightCm,
      };

  PlayerAttributes copyWith({
    int? pace,
    int? shotPower,
    int? strength,
    int? heading,
    int? defending,
    int? dribbling,
    int? workRate,
    int? aggression,
    int? reflexes,
    int? positioning,
    int? saving,
    int? jumping,
    int? oneOnOnes,
    int? longPassing,
    int? passing,
    int? stamina,
    int? injuryRisk,
    int? heightCm,
  }) {
    return PlayerAttributes(
      pace: pace ?? this.pace,
      shotPower: shotPower ?? this.shotPower,
      strength: strength ?? this.strength,
      heading: heading ?? this.heading,
      defending: defending ?? this.defending,
      dribbling: dribbling ?? this.dribbling,
      workRate: workRate ?? this.workRate,
      aggression: aggression ?? this.aggression,
      reflexes: reflexes ?? this.reflexes,
      positioning: positioning ?? this.positioning,
      saving: saving ?? this.saving,
      jumping: jumping ?? this.jumping,
      oneOnOnes: oneOnOnes ?? this.oneOnOnes,
      longPassing: longPassing ?? this.longPassing,
      passing: passing ?? this.passing,
      stamina: stamina ?? this.stamina,
      injuryRisk: injuryRisk ?? this.injuryRisk,
      heightCm: heightCm ?? this.heightCm,
    );
  }
}
