// EN: Erken/Geç/Hiç segmented selector for the auto-substitution timing
//     preference (project doc section 2.4).
// TR: Otomatik oyuncu değişikliği zamanlama tercihi için Erken/Geç/Hiç
//     segmented seçici (proje dokümanı bölüm 2.4).
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/models/auto_substitution_mode.dart';

class AutoSubstitutionSelector extends StatelessWidget {
  const AutoSubstitutionSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final AutoSubstitutionMode value;
  final ValueChanged<AutoSubstitutionMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'tactics.auto_sub.title'.tr(),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          SegmentedButton<AutoSubstitutionMode>(
            segments: [
              ButtonSegment(
                value: AutoSubstitutionMode.early,
                label: Text('tactics.auto_sub.early'.tr()),
              ),
              ButtonSegment(
                value: AutoSubstitutionMode.late,
                label: Text('tactics.auto_sub.late'.tr()),
              ),
              ButtonSegment(
                value: AutoSubstitutionMode.none,
                label: Text('tactics.auto_sub.none'.tr()),
              ),
            ],
            selected: {value},
            onSelectionChanged: (selection) => onChanged(selection.first),
          ),
        ],
      ),
    );
  }
}
