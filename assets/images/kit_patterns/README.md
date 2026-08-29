<!--
EN: Placeholder. The club identity system needs 19 single-color mask PNGs
    here (KitPattern.plain has no asset — a solid-color kit), one per
    remaining KitPattern value (see lib/features/club_identity/domain/
    models/kit_pattern.dart for the exact 19 filenames it expects, e.g.
    `vertical_stripes_thin.png`, `sash.png`...). Each mask must be a solid,
    single flat color (only the painted region) on a transparent background,
    covering the full square canvas edge-to-edge — it gets clipped to the
    jersey silhouette (jersey_shape.dart, which stays procedurally drawn)
    at render time, see KitPainter. Until a given file exists, that kit
    simply renders without the pattern layer (solid-color jersey only) —
    no Firestore schema change needed either way.
TR: Yer tutucu. Kulüp kimliği sistemi buraya 19 tek renkli maske PNG'e
    ihtiyaç duyuyor (KitPattern.plain'in asset'i yok — düz renkli bir
    forma), kalan her KitPattern değeri için bir tane (beklediği tam 19
    dosya adı için bkz. lib/features/club_identity/domain/models/
    kit_pattern.dart, örn. `vertical_stripes_thin.png`, `sash.png`...).
    Her maske, şeffaf bir arka plan üzerinde düz, tek bir renk (sadece
    boyanan bölge) olmalı, kare tuvalin tamamını uçtan uca kaplamalı —
    render sırasında forma silüetine (jersey_shape.dart, hâlâ prosedürel
    çizilir) kırpılır, bkz. KitPainter. Belirli bir dosya henüz yoksa, o
    forma sadece desen katmanı olmadan render edilir (sadece düz renkli
    forma) — her iki durumda da Firestore şeması değişmez.
-->
