// EN: Placeholder formulas connecting the Training Ground and Medical
//     Center facility levels to how long a training session takes and how
//     much growth xp (see player_growth.dart) it rewards — the concrete
//     "işin matematiğini doğru şekilde kurman gerekiyor" the project owner
//     asked for. Both facilities get a real, distinct effect: a higher
//     Training Ground shortens sessions, a higher Medical Center (faster
//     player recovery) makes each session worth more xp. The developer's
//     placeholder numbers per the project plan, to be tuned after user
//     playtesting like every other formula in this codebase.
// TR: Antrenman Sahası ve Sağlık Merkezi tesis seviyelerini, bir antrenman
//     seansının ne kadar sürdüğüne ve ne kadar gelişim xp'si (bkz.
//     player_growth.dart) ödüllendirdiğine bağlayan yer tutucu formüller —
//     proje sahibinin istediği somut "işin matematiğini doğru şekilde
//     kurman gerekiyor". Her iki tesis de gerçek, ayrı bir etkiye sahip:
//     daha yüksek bir Antrenman Sahası seansları kısaltır, daha yüksek bir
//     Sağlık Merkezi (daha hızlı oyuncu toparlanması) her seansı daha
//     değerli xp yapar. Bu koddaki her diğer formül gibi, proje planına
//     göre geliştiricinin yer tutucu sayıları, kullanıcı playtest'i sonrası ince
//     ayar yapılacak.
Duration trainingSessionDuration(int trainingGroundLevel) {
  final minutes = (180 - trainingGroundLevel * 20).clamp(60, 180);
  return Duration(minutes: minutes);
}

int trainingXpReward({required int trainingGroundLevel, required int medicalCenterLevel}) {
  return 30 + trainingGroundLevel * 5 + medicalCenterLevel * 3;
}
