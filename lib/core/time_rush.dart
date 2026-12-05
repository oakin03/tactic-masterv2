// EN: Shared math for the two real-time-based systems in this project —
//     facility upgrades and player training (Faz 18, project owner spec:
//     "bu tesis gelişimleri ve antrenman sonuçları gerçek zamana göre
//     işleyecek, reklam izleyerek süreleri kısaltılabilecek... elmasla da
//     bitirilebilecek, kaç elmas istediği kalan saate göre hesaplanacak.
//     tesisler de aynı şekilde"). [kAdsEnabled] gates real rewarded-ad
//     integration — false for now per explicit instruction ("reklam
//     ekleme ve reklam normalde belli bi saat kısaltacak ama bu butonlar
//     şimdilik direkt tamamlasın, reklam işini sonra ekleriz"): every
//     "reklam izle" button in this codebase currently just finishes the
//     timer immediately instead of actually showing an ad, gated behind
//     this single constant so flipping it on later is a one-line change
//     once real ad SDK integration lands.
// TR: Bu projedeki iki gerçek-zamana-dayalı sistem için — tesis
//     yükseltmeleri ve oyuncu antrenmanı — paylaşılan matematik (Faz 18,
//     proje sahibi talimatı: "bu tesis gelişimleri ve antrenman sonuçları
//     gerçek zamana göre işleyecek, reklam izleyerek süreleri
//     kısaltılabilecek... elmasla da bitirilebilecek, kaç elmas istediği
//     kalan saate göre hesaplanacak. tesisler de aynı şekilde").
//     [kAdsEnabled], gerçek ödüllü reklam entegrasyonunu kapatır — açık
//     talimata göre şimdilik false ("reklam ekleme ve reklam normalde
//     belli bi saat kısaltacak ama bu butonlar şimdilik direkt tamamlasın,
//     reklam işini sonra ekleriz"): bu koddaki her "reklam izle" butonu şu
//     an gerçekten bir reklam göstermek yerine sayacı anında bitiriyor, bu
//     tek sabitin arkasına gizlenmiş, böylece gerçek reklam SDK entegrasyonu
//     geldiğinde bunu açmak tek satırlık bir değişiklik olur.
const kAdsEnabled = false;

/// EN: Diamond cost to instantly finish a pending timer, scaled by how much
/// time is actually left — 1 diamond per 5 minutes remaining (rounded up),
/// clamped to a sane [1, 200] range so a freshly-started multi-hour timer
/// doesn't demand an absurd diamond count. The developer's placeholder rate per the
/// project plan, to be tuned after user playtesting like every other
/// formula in this codebase.
/// TR: Bekleyen bir sayacı anında bitirmenin elmas maliyeti, gerçekte ne
/// kadar süre kaldığına göre ölçeklenir — kalan her 5 dakika için 1 elmas
/// (yukarı yuvarlanır), makul bir [1, 200] aralığına sınırlanır, böylece
/// yeni başlamış çok saatlik bir sayaç saçma bir elmas sayısı istemez. Bu
/// koddaki her diğer formül gibi, proje planına göre geliştiricinin yer tutucu
/// oranı, kullanıcı playtest'i sonrası ince ayar yapılacak.
int diamondsToRush(Duration remaining) {
  if (remaining <= Duration.zero) return 0;
  final minutes = remaining.inMinutes + 1;
  return (minutes / 5).ceil().clamp(1, 200);
}
