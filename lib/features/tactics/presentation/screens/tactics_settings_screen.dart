// EN: Tactics settings screen (Faz 10 user feedback — split out of the main
//     Tactics screen, which used to have the auto-substitution selector
//     inline). Faz 17 moved team aggression / mentality / pressing / passing
//     style out of here onto the main Tactics screen as inline quick-tactic
//     launcher chips (project owner spec — see
//     tactic_quick_settings_bar.dart's header), leaving auto-substitution
//     timing as the only setting left in this sub-screen. Edits a local copy
//     of the [Lineup] it's given and pops it back to the caller on Confirm —
//     it never touches Firestore itself, matching TacticsScreen's own "hold
//     edits locally, only the main Confirm button persists" pattern (see
//     that screen's header comment), so a formation/lineup edit in progress
//     there is never lost by a trip through here.
// TR: Taktik ayarları ekranı (Faz 10 kullanıcı geri bildirimi — otomatik
//     oyuncu değişikliği seçicisinin satır içinde olduğu ana Taktik
//     ekranından ayrıldı). Faz 17, takım sertliği / mentalite / pres / pas
//     stilini buradan ana Taktik ekranına, satır içi hızlı-taktik çipleri
//     olarak taşıdı (proje sahibinin talimatı — bkz.
//     tactic_quick_settings_bar.dart'ın başlığı), bu alt ekranda tek ayar
//     olarak otomatik oyuncu değişikliği zamanlaması kaldı. Kendisine
//     verilen [Lineup]'ın yerel bir kopyasını düzenler ve Onayla'da bunu
//     çağırana geri döndürür — kendisi asla Firestore'a dokunmaz,
//     TacticsScreen'in kendi "değişiklikleri yerelde tut, sadece ana Onayla
//     butonu kalıcı hale getirir" deseniyle aynı (o ekranın başlık
//     yorumuna bakın), böylece orada devam eden bir formasyon/diziliş
//     düzenlemesi buradan bir ziyaretle asla kaybolmaz.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/models/lineup.dart';
import '../widgets/auto_substitution_selector.dart';

class TacticsSettingsScreen extends StatefulWidget {
  const TacticsSettingsScreen({super.key, required this.lineup});

  final Lineup lineup;

  @override
  State<TacticsSettingsScreen> createState() => _TacticsSettingsScreenState();
}

class _TacticsSettingsScreenState extends State<TacticsSettingsScreen> {
  late Lineup _pending = widget.lineup;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('tactics.settings.title'.tr())),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  AutoSubstitutionSelector(
                    value: _pending.autoSubstitution,
                    onChanged: (mode) =>
                        setState(() => _pending = _pending.withAutoSubstitution(mode)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(_pending),
                  child: Text('common.confirm'.tr()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
