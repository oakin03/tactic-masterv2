// EN: The 4 league tiers a club progresses through (project doc section 8.1
//     — trophies are awarded per league TYPE, not per level within a tier).
// TR: Bir kulübün ilerlediği 4 lig seviyesi (proje dokümanı bölüm 8.1 —
//     kupalar bir kademe içindeki seviyeye göre değil, lig TÜRÜNE göre
//     verilir).
enum LeagueType {
  bronze('bronze'),
  silver('silver'),
  gold('gold'),
  platinum('platinum');

  const LeagueType(this.code);

  final String code;

  static LeagueType fromCode(String code) {
    return LeagueType.values.firstWhere(
      (type) => type.code == code,
      orElse: () => throw ArgumentError('Unknown LeagueType code: $code'),
    );
  }
}
