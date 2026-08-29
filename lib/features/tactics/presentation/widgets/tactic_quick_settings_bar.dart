// EN: The row of 4 quick-tactic launcher chips shown on the main Tactics
//     screen, right below the pitch — Faz 17, replacing the old "Oyun Stili"
//     5-icon single-select row entirely (project owner spec: "orada 5 tane
//     kutucuk var onların hepsi taktik ayarlama butonları olacak"). Each
//     chip is a [TacticOptionLauncher] for one of Mentalite/Sertlik/Pres/Pas
//     Stili; all four edit the same [Lineup] the rest of the screen holds in
//     local state, so — like the formation picker and drag-and-drop —
//     nothing here touches Firestore until the screen's own Confirm button.
// TR: Ana Taktik ekranında, sahanın hemen altında gösterilen 4 hızlı-taktik
//     çipi satırı — Faz 17, eski "Oyun Stili" 5-ikonlu tekli-seçim satırının
//     tamamen yerine (proje sahibinin talimatı: "orada 5 tane kutucuk var
//     onların hepsi taktik ayarlama butonları olacak"). Her çip, Mentalite/
//     Sertlik/Pres/Pas Stili'nden birinin [TacticOptionLauncher]'ıdır;
//     dördü de ekranın geri kalanının yerel state'te tuttuğu aynı [Lineup]'ı
//     düzenler, bu yüzden — formasyon seçici ve sürükle-bırak gibi — ekranın
//     kendi Onayla butonuna kadar burada hiçbir şey Firestore'a dokunmaz.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/models/lineup.dart';
import '../../domain/models/mentality.dart';
import '../../domain/models/passing_style.dart';
import '../../domain/models/pressing_intensity.dart';
import '../../domain/models/team_aggression.dart';
import 'tactic_option_launcher.dart';

class TacticQuickSettingsBar extends StatelessWidget {
  const TacticQuickSettingsBar({super.key, required this.lineup, required this.onChanged});

  final Lineup lineup;
  final ValueChanged<Lineup> onChanged;

  static String _mentalityLabel(Mentality value) => 'tactics.mentality.${value.code}'.tr();
  static String _aggressionLabel(TeamAggression value) => 'tactics.aggression.${value.code}'.tr();
  static String _pressingLabel(PressingIntensity value) => 'tactics.pressing.${value.code}'.tr();
  static String _passingStyleLabel(PassingStyle value) => 'tactics.passing_style.${value.code}'.tr();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Expanded(
            child: TacticOptionLauncher<Mentality>(
              icon: Icons.bolt,
              label: 'tactics.mentality.title'.tr(),
              valueLabel: _mentalityLabel(lineup.mentality),
              options: Mentality.values,
              optionLabelBuilder: _mentalityLabel,
              selected: lineup.mentality,
              onSelected: (value) => onChanged(lineup.withMentality(value)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TacticOptionLauncher<TeamAggression>(
              icon: Icons.sports_mma,
              label: 'tactics.aggression.title'.tr(),
              valueLabel: _aggressionLabel(lineup.aggression),
              options: TeamAggression.values,
              optionLabelBuilder: _aggressionLabel,
              selected: lineup.aggression,
              onSelected: (value) => onChanged(lineup.withAggression(value)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TacticOptionLauncher<PressingIntensity>(
              icon: Icons.speed,
              label: 'tactics.pressing.title'.tr(),
              valueLabel: _pressingLabel(lineup.pressing),
              options: PressingIntensity.values,
              optionLabelBuilder: _pressingLabel,
              selected: lineup.pressing,
              onSelected: (value) => onChanged(lineup.withPressing(value)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TacticOptionLauncher<PassingStyle>(
              icon: Icons.compare_arrows,
              label: 'tactics.passing_style.title'.tr(),
              valueLabel: _passingStyleLabel(lineup.passingStyle),
              options: PassingStyle.values,
              optionLabelBuilder: _passingStyleLabel,
              selected: lineup.passingStyle,
              onSelected: (value) => onChanged(lineup.withPassingStyle(value)),
            ),
          ),
        ],
      ),
    );
  }
}
