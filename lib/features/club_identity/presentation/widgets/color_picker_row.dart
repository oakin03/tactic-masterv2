// EN: Horizontal scrollable strip of clubColorPalette swatches — used 3
//     times per kit/crest (Renk 1/2/3) on the identity setup screen. Each
//     swatch is a plain colored circle; the selected one gets a ring, same
//     highlight convention as OptionPickerRow.
// TR: clubColorPalette örneklerinin yatay kaydırmalı şeridi — kimlik
//     kurulum ekranında kadro/amblem başına 3 kez kullanılır (Renk 1/2/3).
//     Her örnek düz renkli bir daire; seçilen bir halka alır, OptionPickerRow
//     ile aynı vurgu geleneği.
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/club_color_palette.dart';

class ColorPickerRow extends StatelessWidget {
  const ColorPickerRow({super.key, required this.selected, required this.onSelected});

  final Color selected;
  final ValueChanged<Color> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: clubColorPalette.length,
        itemBuilder: (context, index) {
          final color = clubColorPalette[index];
          final isSelected = color.toARGB32() == selected.toARGB32();
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GestureDetector(
              onTap: () => onSelected(color),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  border: Border.all(
                    color: isSelected ? AppColors.accent : AppColors.border,
                    width: isSelected ? 3 : 1,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
