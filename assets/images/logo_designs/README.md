<!--
EN: Placeholder. The club crest system needs 20 LogoDesign pairs here, each
    a matched pair of two transparent-background PNGs: `logo_01_base.png` /
    `logo_01_detail.png` through `logo_20_base.png` / `logo_20_detail.png`.
    Both files in a pair must share the same canvas/alignment — the app
    overlays them (base tinted color1, detail tinted color2, masked to
    base's own alpha) via CrestCompositePainter, so any misalignment between
    the two files in a pair shows up directly in the composited crest. Each
    design should be ONE deliberate emblem split into two files, not two
    independently-chosen pieces — see LogoDesign's header
    (lib/features/club_identity/domain/models/logo_design.dart) for why.
    Until a design's files are added, ClubCrestWidget shows a simple grey
    placeholder badge instead of a broken-image error.
TR: Yer tutucu. Kulüp amblemi sistemi burada 20 LogoDesign çifti gerektirir,
    her biri şeffaf arka planlı iki PNG'nin eşleşen bir çifti: `logo_01_base.
    png` / `logo_01_detail.png`'den `logo_20_base.png` / `logo_20_detail.
    png`'ye kadar. Bir çiftteki iki dosya da aynı tuval/hizalamayı
    paylaşmalı — uygulama bunları CrestCompositePainter ile üst üste bindirir
    (base color1 ile, detail color2 ile renklendirilmiş, base'in kendi
    alfasına maskelenmiş), bu yüzden bir çiftteki iki dosya arasındaki
    herhangi bir hizasızlık doğrudan kompoze edilmiş amblemde görünür. Her
    tasarım, bağımsız seçilmiş iki parça değil, ikiye bölünmüş TEK, kasıtlı
    bir amblem olmalı — nedeni için LogoDesign'ın başlığına bakın (lib/
    features/club_identity/domain/models/logo_design.dart). Bir tasarımın
    dosyaları eklenmeden önce, ClubCrestWidget kırık-görsel hatası yerine
    basit gri bir placeholder rozeti gösterir.
-->
