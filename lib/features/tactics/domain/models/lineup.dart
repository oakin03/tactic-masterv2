// EN: Immutable domain model mirroring clubs/{clubId}/tactics/current in
//     Firestore: the chosen formation, which squad player sits in each
//     formation slot, an explicit ordered bench (Faz 10 — capped at
//     [benchSlotCount]), and the auto-substitution timing preference.
//     "Rezerv" (reserve) is deliberately NOT a field here: per the user's
//     own framing it's just "whoever doesn't fit in the XI or the bench" —
//     a squad member who is neither in [slotAssignments] nor
//     [benchPlayerIds] is, by definition, in reserve. Screens compute that
//     set themselves (squad minus the two explicit lists) rather than this
//     model tracking a third list that would just be redundant with the
//     other two.
// TR: Firestore'daki clubs/{clubId}/tactics/current dokümanını yansıtan
//     immutable domain modeli: seçilen formasyon, her formasyon slotunda
//     hangi kadro oyuncusunun oturduğu, açık sıralı bir yedek listesi (Faz
//     10 — [benchSlotCount] ile sınırlı) ve otomatik oyuncu değişikliği
//     zamanlama tercihi. "Rezerv" bilerek burada bir alan DEĞİL: kullanıcının
//     kendi tanımına göre sadece "ilk 11'e ya da yedeğe sığmayan herkes" —
//     [slotAssignments]'ta da [benchPlayerIds]'de de olmayan bir kadro
//     oyuncusu, tanım gereği rezervdedir. Ekranlar bu kümeyi kendileri
//     hesaplar (kadro eksi bu iki açık liste), bu model diğer ikisiyle
//     zaten aynı bilgiyi taşıyacak üçüncü bir liste tutmaz.
import '../../../player/domain/models/player.dart';
import 'auto_substitution_mode.dart';
import 'formation.dart';
import 'mentality.dart';
import 'passing_style.dart';
import 'pressing_intensity.dart';
import 'team_aggression.dart';

/// EN: Maximum number of squad players that may sit on the explicit bench;
/// everyone else not in the starting XI falls to reserve. The developer's
/// placeholder per the project plan (user asked for exactly 10).
/// TR: Açık yedek listesinde oturabilecek azami kadro oyuncusu sayısı; ilk
/// 11'de olmayan herkes rezerve düşer. Proje planına göre geliştiricinin yer
/// tutucusu (kullanıcı tam olarak 10 istedi).
const benchSlotCount = 10;

class Lineup {
  const Lineup({
    required this.formationId,
    required this.slotAssignments,
    required this.benchPlayerIds,
    required this.autoSubstitution,
    this.aggression = TeamAggression.balanced,
    this.mentality = Mentality.balanced,
    this.pressing = PressingIntensity.medium,
    this.passingStyle = PassingStyle.medium,
  });

  factory Lineup.fromFirestore(Map<String, dynamic> data) {
    final rawAssignments = data['lineup'] as Map<String, dynamic>? ?? {};
    final rawBench = data['bench'] as List<dynamic>? ?? const [];
    return Lineup(
      formationId: data['formation'] as String,
      slotAssignments: rawAssignments.map(
        (slotId, playerId) => MapEntry(slotId, playerId as String),
      ),
      benchPlayerIds: rawBench.map((id) => id as String).toList(),
      autoSubstitution: AutoSubstitutionMode.fromCode(
        (data['autoSubstitution'] as Map<String, dynamic>?)?['mode']
                as String? ??
            'none',
      ),
      aggression: TeamAggression.fromCode(data['aggression'] as String? ?? 'balanced'),
      mentality: Mentality.fromCode(data['mentality'] as String? ?? 'balanced'),
      pressing: PressingIntensity.fromCode(data['pressing'] as String? ?? 'medium'),
      passingStyle: PassingStyle.fromCode(data['passingStyle'] as String? ?? 'medium'),
    );
  }

  /// EN: Builds a sensible default lineup for a formation given a squad:
  /// for each slot, picks the highest-rated unassigned player matching the
  /// slot's exact position, falling back to the same position category, and
  /// finally to any remaining player. The next [benchSlotCount] highest-rated
  /// leftover players seed the bench; everyone else starts in reserve. Used
  /// the first time a club visits the tactics screen (no saved
  /// tactics/current document yet).
  /// TR: Bir kadro verildiğinde formasyon için makul bir varsayılan diziliş
  /// oluşturur: her slot için, slotun tam mevkisiyle eşleşen, atanmamış en
  /// yüksek ratingli oyuncuyu seçer; bulamazsa aynı mevki kategorisine,
  /// bulamazsa kalan herhangi bir oyuncuya düşer. Kalan en yüksek ratingli
  /// [benchSlotCount] oyuncu yedeği tohumlar; geri kalan herkes rezervde
  /// başlar. Bir kulübün taktik ekranını ilk ziyaretinde kullanılır (henüz
  /// kaydedilmiş tactics/current dokümanı yokken).
  factory Lineup.initial(Formation formation, List<Player> squad) {
    final remaining = [...squad]
      ..sort((a, b) => b.overallRating.compareTo(a.overallRating));
    final assignments = <String, String>{};

    for (final slot in formation.slots) {
      Player? pick;
      for (final candidate in remaining) {
        if (candidate.position == slot.position) {
          pick = candidate;
          break;
        }
      }
      pick ??= remaining
          .where((candidate) => candidate.position.category == slot.position.category)
          .firstOrNull;
      pick ??= remaining.firstOrNull;

      if (pick != null) {
        assignments[slot.id] = pick.id;
        remaining.remove(pick);
      }
    }

    return Lineup(
      formationId: formation.id,
      slotAssignments: assignments,
      benchPlayerIds: remaining.take(benchSlotCount).map((p) => p.id).toList(),
      autoSubstitution: AutoSubstitutionMode.none,
    );
  }

  final String formationId;

  /// EN: slotId -> playerId. A slot missing from the map is empty.
  /// TR: slotId -> playerId. Map'te olmayan bir slot boştur.
  final Map<String, String> slotAssignments;

  /// EN: Ordered, explicit, capped at [benchSlotCount]. See the class
  /// header comment for why reserve isn't a field.
  /// TR: Sıralı, açık, [benchSlotCount] ile sınırlı. Rezervin neden bir alan
  /// olmadığı için sınıfın başlık yorumuna bakın.
  final List<String> benchPlayerIds;
  final AutoSubstitutionMode autoSubstitution;

  /// EN: Quick tactic settings (Faz 10, expanded Faz 17 into 4 named
  /// categories per project owner request — replaced the old 0-100 attack/
  /// press sliders with discrete, menu-driven choices): how hard the team
  /// tackles, its overall attacking mentality, how high it presses, and its
  /// preferred passing distance. All four feed MatchEngine.simulate's
  /// placeholder formulas (see that file's header).
  /// TR: Hızlı taktik ayarları (Faz 10, Faz 17'de proje sahibinin isteğiyle 4
  /// isimlendirilmiş kategoriye genişletildi — eski 0-100 hücum/pres
  /// kaydırıcılarının yerine ayrık, menü tabanlı seçimler): takımın ne kadar
  /// sert müdahale ettiği, genel hücum mentalitesi, ne kadar yukarıda pres
  /// yaptığı ve tercih ettiği pas mesafesi. Dördü de MatchEngine.simulate'in
  /// yer tutucu formüllerini besler (o dosyanın başlığına bakın).
  final TeamAggression aggression;
  final Mentality mentality;
  final PressingIntensity pressing;
  final PassingStyle passingStyle;

  Formation get formation => formationById(formationId);

  String? playerIdAt(String slotId) => slotAssignments[slotId];

  String? slotIdOf(String playerId) {
    for (final entry in slotAssignments.entries) {
      if (entry.value == playerId) return entry.key;
    }
    return null;
  }

  /// EN: True if [playerId] is neither starting nor on the bench — i.e. in
  /// reserve, per the class header comment's definition.
  /// TR: [playerId] ne ilk 11'de ne yedektaysa true döner — yani sınıfın
  /// başlık yorumundaki tanıma göre rezervde.
  bool isInReserve(String playerId) {
    return !slotAssignments.containsValue(playerId) && !benchPlayerIds.contains(playerId);
  }

  /// EN: Returns a new Lineup with the players at [slotIdA] and [slotIdB]
  /// swapped (either side may be empty).
  /// TR: [slotIdA] ve [slotIdB] konumundaki oyuncuların yer değiştirdiği yeni
  /// bir Lineup döner (her iki taraf da boş olabilir).
  Lineup withSwappedSlots(String slotIdA, String slotIdB) {
    final updated = Map<String, String>.from(slotAssignments);
    final playerA = updated[slotIdA];
    final playerB = updated[slotIdB];

    if (playerB != null) {
      updated[slotIdA] = playerB;
    } else {
      updated.remove(slotIdA);
    }
    if (playerA != null) {
      updated[slotIdB] = playerA;
    } else {
      updated.remove(slotIdB);
    }

    return _copyWith(slotAssignments: updated);
  }

  /// EN: Moves [playerId] (from the bench or reserve) into [slotId], sending
  /// that slot's current occupant (if any) to reserve — the same "just drop
  /// out of every explicit list" behavior [withPlayerMovedToReserve] uses,
  /// since a displaced starter has no natural bench position to take.
  /// TR: [playerId]'yi (yedekten ya da rezervden) [slotId]'ye taşır, o
  /// slotun mevcut sahibini (varsa) rezerve gönderir — yerinden edilen bir
  /// oyuncunun doğal bir yedek konumu olmadığından, [withPlayerMovedToReserve]'in
  /// kullandığı aynı "tüm açık listelerden çıkar" davranışı.
  Lineup withPlayerAssignedToSlot(String playerId, String slotId) {
    final updatedSlots = Map<String, String>.from(slotAssignments)
      ..removeWhere((_, value) => value == playerId)
      ..[slotId] = playerId;
    final updatedBench = [...benchPlayerIds]..remove(playerId);
    return _copyWith(slotAssignments: updatedSlots, benchPlayerIds: updatedBench);
  }

  /// EN: Moves [playerId] onto the bench (from the XI or reserve), inserting
  /// at [atIndex] if given (otherwise appended). If the bench is already at
  /// [benchSlotCount], the last player on the bench is evicted to reserve to
  /// make room — bench order is meaningful (squad-number-style), so a new
  /// arrival always displaces the lowest-priority existing bench player,
  /// never a slot-assignment silently dropped elsewhere.
  /// TR: [playerId]'yi (ilk 11'den ya da rezervden) yedeğe taşır, [atIndex]
  /// verilmişse o indekse ekler (aksi halde sona ekler). Yedek zaten
  /// [benchSlotCount]'taysa, yer açmak için yedekteki son oyuncu rezerve
  /// atılır — yedek sırası anlamlıdır (forma numarası tarzı), bu yüzden
  /// yeni bir gelen her zaman en düşük öncelikli mevcut yedek oyuncusunun
  /// yerini alır, başka bir yerde sessizce düşürülen bir slot ataması değil.
  Lineup withPlayerMovedToBench(String playerId, {int? atIndex}) {
    final updatedSlots = Map<String, String>.from(slotAssignments)
      ..removeWhere((_, value) => value == playerId);
    final updatedBench = [...benchPlayerIds]..remove(playerId);
    final insertIndex = (atIndex ?? updatedBench.length).clamp(0, updatedBench.length);
    updatedBench.insert(insertIndex, playerId);
    if (updatedBench.length > benchSlotCount) {
      updatedBench.removeLast();
    }
    return _copyWith(slotAssignments: updatedSlots, benchPlayerIds: updatedBench);
  }

  /// EN: Removes [playerId] from the XI and the bench, sending them to
  /// reserve. No-op if they're already in reserve.
  /// TR: [playerId]'yi ilk 11'den ve yedekten çıkarır, rezerve gönderir.
  /// Zaten rezervdeyse hiçbir şey yapmaz.
  Lineup withPlayerMovedToReserve(String playerId) {
    final updatedSlots = Map<String, String>.from(slotAssignments)
      ..removeWhere((_, value) => value == playerId);
    final updatedBench = [...benchPlayerIds]..remove(playerId);
    return _copyWith(slotAssignments: updatedSlots, benchPlayerIds: updatedBench);
  }


  /// EN: Swaps two bench slots' order (both must already be on the bench).
  /// Cosmetic only for now — bench order has no match-engine effect yet.
  /// TR: İki yedek konumunun sırasını değiştirir (ikisi de zaten yedekte
  /// olmalı). Şimdilik sadece görsel — yedek sırasının henüz maç motoruna
  /// bir etkisi yok.
  Lineup withSwappedBenchOrder(String playerIdA, String playerIdB) {
    final indexA = benchPlayerIds.indexOf(playerIdA);
    final indexB = benchPlayerIds.indexOf(playerIdB);
    if (indexA == -1 || indexB == -1) return this;
    final updatedBench = [...benchPlayerIds];
    updatedBench[indexA] = playerIdB;
    updatedBench[indexB] = playerIdA;
    return _copyWith(benchPlayerIds: updatedBench);
  }

  /// EN: If the bench is empty and the squad has players who aren't in the
  /// XI, seeds the bench with the top [benchSlotCount] of them by rating —
  /// used once after loading a legacy saved lineup (from before Faz 10) that
  /// has no bench field, so existing clubs don't see an empty bench full of
  /// reserve-only leftovers on their next visit. A no-op once the bench has
  /// ever been explicitly set (even to a smaller-than-full list).
  /// TR: Yedek boşsa ve kadroda ilk 11'de olmayan oyuncular varsa, en
  /// yüksek ratingli [benchSlotCount] tanesiyle yedeği tohumlar — Faz
  /// 10'dan önceki, yedek alanı olmayan eski bir kaydedilmiş dizilişi
  /// yükledikten sonra bir kere kullanılır, böylece mevcut kulüpler bir
  /// sonraki ziyaretlerinde sadece rezerv artıklarıyla dolu boş bir yedek
  /// görmez. Yedek bir kere açıkça ayarlandıysa (dolu olmayan küçük bir
  /// listeye bile) hiçbir şey yapmaz.
  Lineup withBenchFilledIfEmpty(List<Player> squad) {
    if (benchPlayerIds.isNotEmpty) return this;
    final unassigned = squad
        .where((p) => !slotAssignments.containsValue(p.id))
        .toList()
      ..sort((a, b) => b.overallRating.compareTo(a.overallRating));
    if (unassigned.isEmpty) return this;
    return _copyWith(benchPlayerIds: unassigned.take(benchSlotCount).map((p) => p.id).toList());
  }

  Lineup withFormation(Formation newFormation, List<Player> squad) {
    // EN: Keep every player who already has a slot matching their exact
    //     position in the new formation; re-run the initial heuristic for
    //     the rest so no player is silently dropped. Anyone displaced from
    //     the XI who was already on the bench stays on the bench (their
    //     bench slot is untouched by a formation change); the bench itself
    //     is otherwise left as-is.
    // TR: Yeni formasyonda tam mevkisine uyan bir slotu olan her oyuncuyu
    //     koru; geri kalanlar için başlangıç sezgisel yöntemini tekrar
    //     çalıştır, böylece hiçbir oyuncu sessizce düşürülmez. İlk 11'den
    //     yerinden edilen ama zaten yedekte olan biri yedekte kalır (yedek
    //     konumu bir formasyon değişikliğinden etkilenmez); yedeğin
    //     kendisi aksi halde olduğu gibi bırakılır.
    final assignedPlayerIds = slotAssignments.values.toSet();
    final carriedOver = <String, String>{};
    final usedPlayerIds = <String>{};

    for (final entry in slotAssignments.entries) {
      final playerId = entry.value;
      final oldSlot =
          formation.slots.where((s) => s.id == entry.key).firstOrNull;
      if (oldSlot == null) continue;

      final matchingNewSlot = newFormation.slots
          .where(
            (s) => s.position == oldSlot.position && !carriedOver.containsKey(s.id),
          )
          .firstOrNull;
      if (matchingNewSlot != null && assignedPlayerIds.contains(playerId)) {
        carriedOver[matchingNewSlot.id] = playerId;
        usedPlayerIds.add(playerId);
      }
    }

    final leftoverSquadIds = assignedPlayerIds.difference(usedPlayerIds);
    final leftoverSlots =
        newFormation.slots.where((s) => !carriedOver.containsKey(s.id));

    final leftoverPlayers = squad
        .where((p) => leftoverSquadIds.contains(p.id))
        .toList()
      ..sort((a, b) => b.overallRating.compareTo(a.overallRating));

    for (final slot in leftoverSlots) {
      Player? pick;
      for (final candidate in leftoverPlayers) {
        if (candidate.position == slot.position) {
          pick = candidate;
          break;
        }
      }
      pick ??= leftoverPlayers
          .where((c) => c.position.category == slot.position.category)
          .firstOrNull;
      pick ??= leftoverPlayers.firstOrNull;

      if (pick != null) {
        carriedOver[slot.id] = pick.id;
        leftoverPlayers.remove(pick);
      }
    }

    return _copyWith(formationId: newFormation.id, slotAssignments: carriedOver);
  }

  Lineup withAutoSubstitution(AutoSubstitutionMode mode) {
    return _copyWith(autoSubstitution: mode);
  }

  Lineup withAggression(TeamAggression value) => _copyWith(aggression: value);

  Lineup withMentality(Mentality value) => _copyWith(mentality: value);

  Lineup withPressing(PressingIntensity value) => _copyWith(pressing: value);

  Lineup withPassingStyle(PassingStyle value) => _copyWith(passingStyle: value);

  Lineup _copyWith({
    String? formationId,
    Map<String, String>? slotAssignments,
    List<String>? benchPlayerIds,
    AutoSubstitutionMode? autoSubstitution,
    TeamAggression? aggression,
    Mentality? mentality,
    PressingIntensity? pressing,
    PassingStyle? passingStyle,
  }) {
    return Lineup(
      formationId: formationId ?? this.formationId,
      slotAssignments: slotAssignments ?? this.slotAssignments,
      benchPlayerIds: benchPlayerIds ?? this.benchPlayerIds,
      autoSubstitution: autoSubstitution ?? this.autoSubstitution,
      aggression: aggression ?? this.aggression,
      mentality: mentality ?? this.mentality,
      pressing: pressing ?? this.pressing,
      passingStyle: passingStyle ?? this.passingStyle,
    );
  }

  Map<String, dynamic> toFirestoreMap() => {
        'formation': formationId,
        'lineup': slotAssignments,
        'bench': benchPlayerIds,
        'autoSubstitution': {'mode': autoSubstitution.code},
        'aggression': aggression.code,
        'mentality': mentality.code,
        'pressing': pressing.code,
        'passingStyle': passingStyle.code,
      };
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
