// EN: Horizontal scrollable row of selectable option tiles — shared by
//     the shape/pattern/icon/kit-pattern pickers on the identity setup
//     screen (project doc: each of the 4 crest layers and the kit pattern
//     picks from a fixed option list the same way). The caller supplies
//     [tileBuilder] so each picker can render its own kind of preview
//     (a mini shape outline, a mini pattern swatch, a tinted icon...)
//     while the selection/highlight/scroll behavior stays identical
//     everywhere.
// TR: Seçilebilir seçenek kartlarının yatay kaydırmalı satırı — kimlik
//     kurulum ekranındaki şekil/desen/simge/forma-deseni seçicileri
//     tarafından paylaşılır (proje dokümanı: 4 amblem katmanının her biri
//     ve forma deseni seçicisi aynı şekilde sabit bir seçenek listesinden
//     seçer). Çağıran [tileBuilder]'ı sağlar, böylece her seçici kendi
//     önizleme türünü render edebilir (mini bir şekil ana hattı, mini bir
//     desen örneği, renklendirilmiş bir simge...) seçim/vurgu/kaydırma
//     davranışı her yerde aynı kalırken.
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

class OptionPickerRow<T> extends StatelessWidget {
  const OptionPickerRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.tileBuilder,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final Widget Function(T option) tileBuilder;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 64,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        itemBuilder: (context, index) {
          final option = options[index];
          final isSelected = option == selected;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GestureDetector(
              onTap: () => onSelected(option),
              child: Container(
                width: 52,
                height: 52,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? AppColors.accent : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: tileBuilder(option),
              ),
            ),
          );
        },
      ),
    );
  }
}
