// EN: Collapsible formation menu (project doc section 2.3): opens as a
//     bottom sheet, closes when tapping outside it or picking a formation.
// TR: Açılıp kapanabilir taktik menüsü (proje dokümanı bölüm 2.3): bottom
//     sheet olarak açılır, dışına tıklandığında veya bir formasyon
//     seçildiğinde kapanır.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/models/formation.dart';

Future<Formation?> showFormationSelectorSheet(
  BuildContext context, {
  required String currentFormationId,
}) {
  return showModalBottomSheet<Formation>(
    context: context,
    builder: (context) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'tactics.select_formation'.tr(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final formation in kFormations)
              ListTile(
                title: Text(formation.displayName),
                trailing: formation.id == currentFormationId
                    ? const Icon(Icons.check, color: AppColors.accent)
                    : null,
                onTap: () => Navigator.of(context).pop(formation),
              ),
          ],
        ),
      );
    },
  );
}
