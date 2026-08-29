// EN: A single quick-tactic chip (icon + category name + current value) that,
//     when tapped, opens a small popup of square option tiles directly above
//     itself — project owner spec (Faz 17, exact wording): "menü de hemen
//     üstünde açılacak... yan yana duran kareler... hangisini seçersen onu
//     taktik olarak kullanacak ve menüyü kapatacak (boşluğa tıklarsan da
//     menü kapanacak)". Used 4 times side-by-side by TacticQuickSettingsBar
//     (Mentalite/Sertlik/Pres/Pas Stili), each with a different option count
//     (3-5) — the popup's width is content-driven so it works for any count.
//     Implemented with CompositedTransformTarget/Follower rather than
//     showMenu/showDialog: `targetAnchor: topCenter` + `followerAnchor:
//     bottomCenter` centers the popup above the chip regardless of either
//     widget's width, which a fixed-position dialog can't do per-chip. A
//     full-screen transparent barrier below the popup in the same
//     OverlayEntry closes it on an outside tap without consuming the tap
//     itself (so it also works as a generic "dismiss" for taps elsewhere on
//     the screen).
// TR: Dokunulduğunda tam üstünde küçük, kare seçenek kutucuklarından oluşan
//     bir açılır menü gösteren tek bir hızlı-taktik çipi (ikon + kategori adı
//     + mevcut değer) — proje sahibinin talimatı (Faz 17, birebir): "menü de
//     hemen üstünde açılacak... yan yana duran kareler... hangisini
//     seçersen onu taktik olarak kullanacak ve menüyü kapatacak (boşluğa
//     tıklarsan da menü kapanacak)". TacticQuickSettingsBar tarafından yan
//     yana 4 kez kullanılır (Mentalite/Sertlik/Pres/Pas Stili), her biri
//     farklı seçenek sayısıyla (3-5) — açılır menünün genişliği içeriğe göre
//     belirlenir, böylece her sayı için çalışır. showMenu/showDialog yerine
//     CompositedTransformTarget/Follower ile uygulandı: `targetAnchor:
//     topCenter` + `followerAnchor: bottomCenter`, iki widget'ın genişliği
//     ne olursa olsun açılır menüyü çipin tam üstünde ortalar — ki sabit
//     konumlu bir dialog bunu çip başına yapamaz. Aynı OverlayEntry
//     içindeki açılır menünün altındaki tam ekran şeffaf bariyer, kendisi
//     dokunuşu tüketmeden dışarıya dokunulduğunda menüyü kapatır (bu yüzden
//     ekranın başka bir yerine dokunmak için de genel bir "kapat" görevi
//     görür).
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

class TacticOptionLauncher<T> extends StatefulWidget {
  const TacticOptionLauncher({
    super.key,
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.options,
    required this.optionLabelBuilder,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final String valueLabel;
  final List<T> options;
  final String Function(T option) optionLabelBuilder;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  State<TacticOptionLauncher<T>> createState() => _TacticOptionLauncherState<T>();
}

class _TacticOptionLauncherState<T> extends State<TacticOptionLauncher<T>> {
  final _link = LayerLink();
  OverlayEntry? _entry;

  @override
  void dispose() {
    _entry?.remove();
    super.dispose();
  }

  void _toggleMenu() {
    if (_entry != null) {
      _closeMenu();
    } else {
      _openMenu();
    }
  }

  void _openMenu() {
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _closeMenu,
            ),
          ),
          CompositedTransformFollower(
            link: _link,
            targetAnchor: Alignment.topCenter,
            followerAnchor: Alignment.bottomCenter,
            offset: const Offset(0, -10),
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 12)],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final option in widget.options)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _OptionTile(
                          label: widget.optionLabelBuilder(option),
                          selected: option == widget.selected,
                          onTap: () {
                            widget.onSelected(option);
                            _closeMenu();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
    overlay.insert(entry);
    setState(() => _entry = entry);
  }

  void _closeMenu() {
    _entry?.remove();
    setState(() => _entry = null);
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = _entry != null;
    return CompositedTransformTarget(
      link: _link,
      child: GestureDetector(
        onTap: _toggleMenu,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: isOpen ? AppColors.accent.withValues(alpha: 0.16) : AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isOpen ? AppColors.accent : AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, color: isOpen ? AppColors.accent : AppColors.textSecondary, size: 20),
              const SizedBox(height: 4),
              Text(
                widget.label,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 2),
              Text(
                widget.valueLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 56,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? AppColors.accent : AppColors.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.black : AppColors.textPrimary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
