// EN: Club identity (logo + forma) setup screen (project doc: "önce logo
//     için konuşursak..." — a 2-step wizard, Logo then Forma, each with a
//     live preview above its pickers that updates the instant any choice
//     changes, per the user's explicit requirement ("her seçim
//     yaptığımızda... dinamik olarak değişecek"). Reached once during
//     first-time setup, right after ClubSetupScreen creates the club (see
//     that screen's header for the navigation hookup). [initialIdentity]
//     is accepted (defaulting to ClubIdentity.initial() when null) purely
//     so this same screen can be reopened later by a future paid "change
//     crest/kit" shop feature without any rewrite — see
//     club_identity_repository.dart's header for why saveIdentity() is a
//     plain overwrite rather than a create-once guard.
// TR: Kulüp kimliği (logo + forma) kurulum ekranı (proje dokümanı: "önce
//     logo için konuşursak..." — 2 adımlı bir sihirbaz, Logo sonra Forma,
//     her biri herhangi bir seçim değiştiği anda güncellenen bir canlı
//     önizlemeyle, kullanıcının açık gereksinimine göre ("her seçim
//     yaptığımızda... dinamik olarak değişecek"). ClubSetupScreen kulübü
//     oluşturduktan hemen sonra, ilk kurulum sırasında bir kez ulaşılır (bu
//     navigasyon bağlantısı için o ekranın başlığına bakın).
//     [initialIdentity] kabul edilir (null iken ClubIdentity.initial()'a
//     varsayılanlanır) sadece bu aynı ekranın ileride ücretli bir
//     "amblem/forma değiştir" mağaza özelliği tarafından hiçbir yeniden
//     yazma olmadan tekrar açılabilmesi için — saveIdentity()'nin neden
//     "bir kez oluştur" koruması yerine düz bir üzerine yazma olduğu için
//     club_identity_repository.dart'ın başlığına bakın.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../domain/models/club_crest.dart';
import '../../domain/models/club_identity.dart';
import '../../domain/models/club_kit.dart';
import '../../domain/models/kit_pattern.dart';
import '../../domain/models/logo_design.dart';
import '../providers/club_identity_providers.dart';
import '../widgets/club_crest_widget.dart';
import '../widgets/club_kit_widget.dart';
import '../widgets/color_picker_row.dart';
import '../widgets/option_picker_row.dart';

class ClubIdentitySetupScreen extends ConsumerStatefulWidget {
  const ClubIdentitySetupScreen({super.key, this.initialIdentity});

  final ClubIdentity? initialIdentity;

  @override
  ConsumerState<ClubIdentitySetupScreen> createState() => _ClubIdentitySetupScreenState();
}

class _ClubIdentitySetupScreenState extends ConsumerState<ClubIdentitySetupScreen> {
  late ClubIdentity _identity = widget.initialIdentity ?? ClubIdentity.initial();
  int _step = 0;
  bool _isSaving = false;

  Future<void> _finish() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(clubIdentityRepositoryProvider).saveIdentity(uid, _identity);
      if (!mounted) return;
      context.go('/tutorial');
    } catch (_) {
      // EN/TR: Without this, a failed write (a dropped connection, a
      // momentary auth-session hiccup right after the app is reopened,
      // etc.) left the button permanently stuck in its loading state with
      // an unhandled exception crashing the screen — see
      // tutorial_screen.dart's identical fix for the real-world case that
      // caused exactly this.
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('common.error_generic'.tr())));
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_step == 0 ? 'club_identity.logo_title'.tr() : 'club_identity.kit_title'.tr()),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: _step == 0 ? _buildLogoStep() : _buildKitStep(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_step == 1)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving ? null : () => setState(() => _step = 0),
                        child: Text('common.back'.tr()),
                      ),
                    ),
                  if (_step == 1) const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isSaving ? null : (_step == 0 ? () => setState(() => _step = 1) : _finish),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(_step == 0 ? 'common.next'.tr() : 'club_identity.finish'.tr()),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoStep() {
    final crest = _identity.crest;
    return Column(
      children: [
        ClubCrestWidget(crest: crest, size: 140),
        const SizedBox(height: 24),
        _sectionLabel('club_identity.design'.tr()),
        OptionPickerRow<LogoDesign>(
          options: LogoDesign.values,
          selected: crest.design,
          onSelected: (design) =>
              setState(() => _identity = _identity.copyWith(crest: crest.copyWith(design: design))),
          tileBuilder: (design) => ClubCrestWidget(
            crest: ClubCrest(design: design, color1: crest.color1, color2: crest.color2),
            size: 44,
          ),
        ),
        const SizedBox(height: 16),
        _colorSection(
          label: 'club_identity.color1'.tr(),
          selected: crest.color1,
          onSelected: (color) =>
              setState(() => _identity = _identity.copyWith(crest: crest.copyWith(color1: color))),
        ),
        _colorSection(
          label: 'club_identity.color2'.tr(),
          selected: crest.color2,
          onSelected: (color) =>
              setState(() => _identity = _identity.copyWith(crest: crest.copyWith(color2: color))),
        ),
      ],
    );
  }

  Widget _buildKitStep() {
    return Column(
      children: [
        _kitEditor(
          title: 'club_identity.home_kit'.tr(),
          kit: _identity.homeKit,
          onChanged: (kit) => setState(() => _identity = _identity.copyWith(homeKit: kit)),
        ),
        const Divider(height: 32),
        _kitEditor(
          title: 'club_identity.away_kit'.tr(),
          kit: _identity.awayKit,
          onChanged: (kit) => setState(() => _identity = _identity.copyWith(awayKit: kit)),
        ),
      ],
    );
  }

  Widget _kitEditor({
    required String title,
    required ClubKit kit,
    required ValueChanged<ClubKit> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Center(child: ClubKitWidget(kit: kit, width: 120)),
        const SizedBox(height: 16),
        _sectionLabel('club_identity.pattern'.tr()),
        OptionPickerRow<KitPattern>(
          options: KitPattern.values,
          selected: kit.pattern,
          onSelected: (pattern) => onChanged(kit.copyWith(pattern: pattern)),
          tileBuilder: (pattern) => _optionTilePreview(pattern.assetPath),
        ),
        const SizedBox(height: 16),
        _colorSection(
          label: 'club_identity.color1'.tr(),
          selected: kit.color1,
          onSelected: (color) => onChanged(kit.copyWith(color1: color)),
        ),
        _colorSection(
          label: 'club_identity.color2'.tr(),
          selected: kit.color2,
          onSelected: (color) => onChanged(kit.copyWith(color2: color)),
        ),
      ],
    );
  }

  /// EN: A picker tile preview for a kit-pattern option — unlike the full
  /// live preview (ClubKitWidget), a tile just needs to show the pattern's
  /// own silhouette so the player can tell options apart, so a plain
  /// tinted `Image.asset` is enough. [assetPath] is null for
  /// KitPattern.plain (shown as a faint dot meaning "no pattern").
  /// TR: Bir forma-deseni seçeneği için seçici kart önizlemesi — tam canlı
  /// önizlemenin (ClubKitWidget) aksine, bir kart sadece desenin kendi
  /// silüetini göstermeli, bu yüzden düz, renklendirilmiş bir
  /// `Image.asset` yeterli. [assetPath], KitPattern.plain için null'dır
  /// ("desen yok" anlamına gelen soluk bir nokta olarak gösterilir).
  Widget _optionTilePreview(String? assetPath) {
    if (assetPath == null) {
      return const Center(child: Icon(Icons.circle_outlined, color: AppColors.textSecondary));
    }
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Image.asset(
        assetPath,
        color: AppColors.accent,
        colorBlendMode: BlendMode.srcIn,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.image_not_supported_outlined, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.accent,
              letterSpacing: 0.5,
            ),
          ),
        ),
      );

  Widget _colorSection({
    required String label,
    required Color selected,
    required ValueChanged<Color> onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionLabel(label),
          ColorPickerRow(selected: selected, onSelected: onSelected),
        ],
      ),
    );
  }
}
