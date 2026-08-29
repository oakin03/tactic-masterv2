// EN: A club crest's single design choice (kulüp kimliği, "logo tasarımı")
//     — 20 variants, replacing the earlier independently-mixed shape+
//     pattern+icon system (project owner feedback: "bu sistemi sevmedim,
//     çok banal kaldı" — generic, independently-combined pieces didn't read
//     as one coherent emblem). Each design is a purpose-matched PAIR of two
//     silhouette PNGs — base and detail — authored together as one emblem
//     under assets/images/logo_designs/, so overlaying them always produces
//     a deliberate result rather than an arbitrary mix. See
//     ClubCrestWidget/CrestCompositePainter for how base (tinted color1)
//     and detail (tinted color2, masked to base's alpha) composite.
// TR: Bir kulüp amblemi için tek bir tasarım seçimi ("logo tasarımı") — 20
//     varyant, önceki bağımsız-karıştırılan şekil+desen+simge sisteminin
//     yerine (proje sahibi geri bildirimi: "bu sistemi sevmedim, çok banal
//     kaldı" — jenerik, bağımsız birleştirilmiş parçalar tutarlı tek bir
//     amblem gibi görünmüyordu). Her tasarım, assets/images/logo_designs/
//     altında birlikte tasarlanmış, amaca uygun eşleşen bir ÇİFT silüet
//     PNG'sidir — base ve detail — böylece üst üste bindirmek her zaman
//     kasıtlı bir sonuç verir, rastgele bir karışım değil. base'in
//     (color1 ile renklendirilmiş) ve detail'in (color2 ile
//     renklendirilmiş, base'in alfasına maskelenmiş) nasıl kompoze edildiği
//     için bkz. ClubCrestWidget/CrestCompositePainter.
enum LogoDesign {
  logo01('logo_01'),
  logo02('logo_02'),
  logo03('logo_03'),
  logo04('logo_04'),
  logo05('logo_05'),
  logo06('logo_06'),
  logo07('logo_07'),
  logo08('logo_08'),
  logo09('logo_09'),
  logo10('logo_10'),
  logo11('logo_11'),
  logo12('logo_12'),
  logo13('logo_13'),
  logo14('logo_14'),
  logo15('logo_15'),
  logo16('logo_16'),
  logo17('logo_17'),
  logo18('logo_18'),
  logo19('logo_19'),
  logo20('logo_20');

  const LogoDesign(this.code);

  final String code;

  static LogoDesign fromCode(String code) {
    return LogoDesign.values.firstWhere(
      (design) => design.code == code,
      orElse: () => throw ArgumentError('Unknown LogoDesign code: $code'),
    );
  }

  /// EN: Fixed asset paths this design renders from once the project owner
  /// adds the files — see ClubCrestWidget for the placeholder fallback
  /// while they're missing.
  /// TR: Proje sahibi dosyaları ekledikten sonra bu tasarımın render
  /// edileceği sabit asset yolları — eksikken placeholder geri dönüşü için
  /// bkz. ClubCrestWidget.
  String get basePath => 'assets/images/logo_designs/${code}_base.png';

  String get detailPath => 'assets/images/logo_designs/${code}_detail.png';
}
