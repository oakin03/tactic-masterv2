// EN: Immutable domain model mirroring clubs/{clubId}/training/current (Faz
//     18) — up to [trainingSlotCount] concurrent training sessions, keyed by
//     slot index (0-3). A brand-new club has no document yet and starts with
//     every slot empty (see [ClubTraining.initial]), same "sensible default
//     before ever written" convention as Lineup.initial/ClubFacilities.initial.
// TR: clubs/{clubId}/training/current dokümanını yansıtan immutable domain
//     modeli (Faz 18) — slot indeksine (0-3) göre anahtarlanmış, en fazla
//     [trainingSlotCount] eşzamanlı antrenman seansı. Yepyeni bir kulübün
//     henüz dokümanı yoktur ve her kutucuk boş başlar (bkz.
//     [ClubTraining.initial]), Lineup.initial/ClubFacilities.initial ile
//     aynı "hiç yazılmadan önce makul varsayılan" geleneği.
import 'training_slot.dart';

/// EN: Total number of training boxes shown on screen — only the first is
/// unlocked for a brand-new club (see [unlockedTrainingSlotCount]); the rest
/// unlock as the Training Ground facility levels up.
/// TR: Ekranda gösterilen toplam antrenman kutucuğu sayısı — yepyeni bir
/// kulüp için sadece ilki açıktır (bkz. [unlockedTrainingSlotCount]); geri
/// kalanı Antrenman Sahası tesisi seviye atladıkça açılır.
const trainingSlotCount = 4;

/// EN: How many of the [trainingSlotCount] boxes are unlocked at a given
/// Training Ground facility level — level 1 unlocks just the first box,
/// each further level unlocks one more, capped at [trainingSlotCount] (so
/// level 4 and 5 both mean "all slots open," leaving level 5 to matter only
/// through the training speed/xp formulas in training_math.dart).
/// TR: Belirli bir Antrenman Sahası tesis seviyesinde [trainingSlotCount]
/// kutucuğundan kaçının açık olduğu — 1. seviye sadece ilk kutucuğu açar,
/// her sonraki seviye bir tane daha açar, [trainingSlotCount] ile sınırlı
/// (bu yüzden 4. ve 5. seviye ikisi de "tüm kutucuklar açık" anlamına
/// gelir, 5. seviye sadece training_math.dart'taki hız/xp formülleri
/// üzerinden anlam kazanır).
int unlockedTrainingSlotCount(int trainingGroundLevel) => trainingGroundLevel.clamp(1, trainingSlotCount);

class ClubTraining {
  const ClubTraining({required this.slots});

  const ClubTraining.initial() : slots = const {};

  factory ClubTraining.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const ClubTraining.initial();
    final rawSlots = data['slots'] as Map<String, dynamic>? ?? const {};
    return ClubTraining(
      slots: {
        for (final entry in rawSlots.entries)
          int.parse(entry.key): TrainingSlot.fromFirestore(entry.value as Map<String, dynamic>),
      },
    );
  }

  /// EN: slotIndex (0-3) -> the session occupying it. Missing = empty.
  /// TR: slotIndex (0-3) -> onu dolduran seans. Eksik = boş.
  final Map<int, TrainingSlot> slots;

  TrainingSlot? slotAt(int index) => slots[index];

  bool isOccupied(int index) => slots.containsKey(index);

  /// EN: Every player currently assigned to any slot — used to exclude
  /// them from a matchday's starting XI (project owner spec: "antrenmana
  /// koyulan oyuncu maçta oynayamayacak") and from being picked into a
  /// second slot at once.
  /// TR: Şu anda herhangi bir kutucuğa atanmış her oyuncu — bir maçdayın
  /// ilk 11'inden hariç tutmak (proje sahibi talimatı: "antrenmana koyulan
  /// oyuncu maçta oynayamayacak") ve aynı anda ikinci bir kutucuğa
  /// seçilmesini engellemek için kullanılır.
  Set<String> get trainingPlayerIds => slots.values.map((s) => s.playerId).toSet();

  ClubTraining withSlot(int index, TrainingSlot? slot) {
    final updated = {...slots};
    if (slot == null) {
      updated.remove(index);
    } else {
      updated[index] = slot;
    }
    return ClubTraining(slots: updated);
  }

  Map<String, dynamic> toFirestoreMap() => {
        'slots': {
          for (final entry in slots.entries) '${entry.key}': entry.value.toFirestoreMap(),
        },
      };
}
