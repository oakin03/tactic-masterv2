// EN: Immutable domain model mirroring clubs/{clubId}/facilities/current
//     (Faz 13; Faz 18 added time-based upgrade tracking — see
//     [pendingUpgradeCompletesAt]). A brand-new club (no saved document yet)
//     is every facility at level 1 with nothing pending — see
//     [ClubFacilities.initial] — mirroring how Lineup.initial/Wallet.zero
//     give every other per-club document a sensible default before it's
//     ever been written.
// TR: clubs/{clubId}/facilities/current dokümanını yansıtan immutable
//     domain modeli (Faz 13; Faz 18, zaman tabanlı yükseltme takibi ekledi
//     — bkz. [pendingUpgradeCompletesAt]). Yepyeni bir kulüp (henüz
//     kaydedilmiş bir dokümanı yok) her tesis 1. seviyede ve hiçbir şey
//     beklemede değildir — bkz. [ClubFacilities.initial] — Lineup.initial/
//     Wallet.zero'nun diğer her kulüp başına dokümana hiç yazılmadan önce
//     makul bir varsayılan vermesiyle aynı.
import 'facility_type.dart';

class ClubFacilities {
  const ClubFacilities({required this.levelByType, required this.pendingUpgradeCompletesAt});

  const ClubFacilities.initial()
      : levelByType = const {
          FacilityType.trainingGround: 1,
          FacilityType.medicalCenter: 1,
          FacilityType.pitchQuality: 1,
          FacilityType.fanZone: 1,
          FacilityType.youthAcademy: 1,
          FacilityType.stadium: 1,
        },
        pendingUpgradeCompletesAt = const {};

  factory ClubFacilities.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const ClubFacilities.initial();
    final rawPending = data['pending'] as Map<String, dynamic>? ?? const {};
    return ClubFacilities(
      levelByType: {
        for (final type in FacilityType.values)
          type: (data[type.code] as num?)?.toInt() ?? 1,
      },
      pendingUpgradeCompletesAt: {
        for (final entry in rawPending.entries)
          FacilityType.fromCode(entry.key): DateTime.fromMillisecondsSinceEpoch((entry.value as num).toInt()),
      },
    );
  }

  final Map<FacilityType, int> levelByType;

  /// EN: Facility types currently mid-upgrade, mapped to when that upgrade
  /// finishes. A type absent from this map has no upgrade in progress.
  /// TR: Şu anda yükseltme sürecinde olan tesis tipleri, o yükseltmenin ne
  /// zaman biteceğine eşlenmiş. Bu map'te olmayan bir tip için devam eden
  /// bir yükseltme yoktur.
  final Map<FacilityType, DateTime> pendingUpgradeCompletesAt;

  int levelOf(FacilityType type) => levelByType[type] ?? 1;

  bool isUpgrading(FacilityType type) => pendingUpgradeCompletesAt.containsKey(type);

  bool canUpgrade(FacilityType type) => levelOf(type) < maxFacilityLevel && !isUpgrading(type);

  /// EN: Cost to go from the current level to the next one; null once
  /// already at [maxFacilityLevel]. See FacilityType.baseCost's header for
  /// the scaling shape.
  /// TR: Mevcut seviyeden bir sonrakine geçmenin maliyeti; zaten
  /// [maxFacilityLevel]'deyse null. Ölçeklendirme şekli için
  /// FacilityType.baseCost'un başlığına bakın.
  int? costToUpgrade(FacilityType type) {
    final level = levelOf(type);
    if (level >= maxFacilityLevel) return null;
    return type.baseCost * level;
  }

  ClubFacilities withLevel(FacilityType type, int level) {
    return ClubFacilities(
      levelByType: {...levelByType, type: level},
      pendingUpgradeCompletesAt: pendingUpgradeCompletesAt,
    );
  }

  ClubFacilities withPendingUpgrade(FacilityType type, DateTime? completesAt) {
    final updated = {...pendingUpgradeCompletesAt};
    if (completesAt == null) {
      updated.remove(type);
    } else {
      updated[type] = completesAt;
    }
    return ClubFacilities(levelByType: levelByType, pendingUpgradeCompletesAt: updated);
  }

  Map<String, dynamic> toFirestoreMap() => {
        for (final entry in levelByType.entries) entry.key.code: entry.value,
        'pending': {
          for (final entry in pendingUpgradeCompletesAt.entries)
            entry.key.code: entry.value.millisecondsSinceEpoch,
        },
      };
}
