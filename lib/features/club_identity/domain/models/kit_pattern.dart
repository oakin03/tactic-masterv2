// EN: A football kit's (forma) pattern — 20 variants (19 real patterns +
//     [plain]). Each non-[plain] value maps to a fixed single-color mask
//     PNG under assets/images/kit_patterns/ that the project owner
//     supplies — see ClubKitWidget for how it's composited: masked to the
//     jersey silhouette (jersey_shape.dart, which stays procedurally drawn
//     — the user never asked to customize the jersey's own outline, only
//     this pattern layer) and tinted with the kit's secondary color.
//     [plain] has no asset ([assetPath] returns null) — a solid-color kit.
//     Originally drawn procedurally with CustomPainter, switched to
//     user-supplied art for the same reason as CrestShape (see that file's
//     header).
// TR: Bir futbol formasının deseni — 20 varyant (19 gerçek desen +
//     [plain]). [plain] dışındaki her değer, proje sahibinin sağlayacağı,
//     assets/images/kit_patterns/ altındaki sabit, tek renkli bir maske
//     PNG'sine eşlenir — nasıl kompoze edildiği için bkz. ClubKitWidget:
//     forma silüetine (jersey_shape.dart, hâlâ prosedürel çizilir —
//     kullanıcı hiç formanın kendi ana hattını özelleştirmek istemedi,
//     sadece bu desen katmanını) maskelenir ve formanın ikincil rengiyle
//     renklendirilir. [plain]'ın hiç asset'i yoktur ([assetPath] null
//     döner) — düz renkli bir forma. Başlangıçta CustomPainter ile
//     prosedürel çizilmişti, CrestShape ile aynı gerekçeyle kullanıcı
//     tarafından sağlanan sanata çevrildi (bkz. o dosyanın başlığı).
enum KitPattern {
  plain('plain'),
  verticalStripesThin('vertical_stripes_thin'),
  verticalStripesWide('vertical_stripes_wide'),
  horizontalHoops('horizontal_hoops'),
  hoopsThick('hoops_thick'),
  sash('sash'),
  halves('halves'),
  quarters('quarters'),
  vNeckPanel('v_neck_panel'),
  sleevesContrast('sleeves_contrast'),
  shoulderStripes('shoulder_stripes'),
  chevronFront('chevron_front'),
  pinstripes('pinstripes'),
  diagonalStripe('diagonal_stripe'),
  borderTrim('border_trim'),
  sidePanels('side_panels'),
  topHalfBlock('top_half_block'),
  bottomHalfBlock('bottom_half_block'),
  crossFront('cross_front'),
  starburstCenter('starburst_center');

  const KitPattern(this.code);

  final String code;

  static KitPattern fromCode(String code) {
    return KitPattern.values.firstWhere(
      (pattern) => pattern.code == code,
      orElse: () => throw ArgumentError('Unknown KitPattern code: $code'),
    );
  }

  /// EN: Returns null for [plain] (nothing to composite — a solid-color
  /// kit).
  /// TR: [plain] için null döner (kompoze edilecek bir şey yok — düz
  /// renkli forma).
  String? get assetPath => this == KitPattern.plain ? null : 'assets/images/kit_patterns/$code.png';
}
