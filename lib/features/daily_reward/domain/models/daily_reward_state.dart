// EN: Immutable domain model mirroring clubs/{clubId}/dailyReward/current
//     (Faz 18). Tracks only the date (not time) of the last claim and which
//     day of the [dailyRewardCycleLength]-day cycle it was — a brand-new
//     club has never claimed ([lastClaimedDate] null), so today's claim is
//     always day 1.
// TR: clubs/{clubId}/dailyReward/current dokümanını yansıtan immutable
//     domain modeli (Faz 18). Sadece son talebin tarihini (saatini değil)
//     ve [dailyRewardCycleLength] günlük döngünün hangi günü olduğunu
//     takip eder — yepyeni bir kulüp hiç talep etmemiştir
//     ([lastClaimedDate] null), bu yüzden bugünkü talep her zaman 1. gündür.
import '../daily_reward_catalog.dart';

class DailyRewardState {
  const DailyRewardState({required this.lastClaimedDate, required this.streakDay});

  const DailyRewardState.initial() : lastClaimedDate = null, streakDay = 0;

  factory DailyRewardState.fromFirestore(Map<String, dynamic>? data) {
    if (data == null) return const DailyRewardState.initial();
    final raw = data['lastClaimedDate'] as num?;
    return DailyRewardState(
      lastClaimedDate: raw == null ? null : DateTime.fromMillisecondsSinceEpoch(raw.toInt()),
      streakDay: (data['streakDay'] as num?)?.toInt() ?? 0,
    );
  }

  final DateTime? lastClaimedDate;

  /// EN: 0 = never claimed; otherwise 1-[dailyRewardCycleLength], the day
  /// index of the last successful claim.
  /// TR: 0 = hiç talep edilmedi; aksi halde 1-[dailyRewardCycleLength], son
  /// başarılı talebin gün indeksi.
  final int streakDay;

  bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  bool get canClaimToday {
    final last = lastClaimedDate;
    return last == null || !_isSameDay(last, DateTime.now());
  }

  /// EN: The day index (1-[dailyRewardCycleLength]) today's claim would
  /// land on — continues the streak if the last claim was yesterday,
  /// otherwise (a gap of 2+ days, or no prior claim) resets to day 1.
  /// TR: Bugünkü talebin düşeceği gün indeksi (1-[dailyRewardCycleLength])
  /// — son talep dünse seriye devam eder, aksi halde (2+ günlük bir boşluk,
  /// ya da önceki talep yok) 1. güne sıfırlanır.
  int get nextDayIndex {
    final last = lastClaimedDate;
    if (last == null) return 1;
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    final isConsecutive = _isSameDay(last, yesterday);
    if (!isConsecutive) return 1;
    return (streakDay % dailyRewardCycleLength) + 1;
  }

  DailyRewardState withClaim(int dayIndex) => DailyRewardState(lastClaimedDate: DateTime.now(), streakDay: dayIndex);

  Map<String, dynamic> toFirestoreMap() => {
        'lastClaimedDate': lastClaimedDate?.millisecondsSinceEpoch,
        'streakDay': streakDay,
      };
}
