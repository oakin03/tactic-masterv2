// EN: Club name entry screen, shown once during first-time setup (project
//     doc sections 2.1's onboarding flow and 14). On success, creates
//     clubs/{uid}, seeds its one-time starter squad (see SquadRepository —
//     every later screen needs a non-empty squad to work with), and
//     navigates to /club-setup/identity (the crest+kit wizard) rather than
//     straight to /tutorial — this doesn't rely on the router's redirect
//     guard re-firing, since creating the club document does not itself
//     emit an auth-state change. Faz 20 added a real logo image (replacing
//     the placeholder gold shield icon) and a full-screen background image
//     — both load from fixed asset paths the project owner supplies (see
//     assets/images/branding/README.md and assets/images/onboarding/
//     README.md for exact filenames/sizes), with an `errorBuilder` fallback
//     to the old placeholder look for either one until its file exists —
//     same Image.asset+errorBuilder resilience pattern as
//     player_photo.dart's PlayerAvatarImage. A dark scrim sits between the
//     background image and the form so the white/gold text stays readable
//     regardless of what photo ends up there.
// TR: İlk kurulumda bir kez gösterilen kulüp adı ekranı (proje dokümanı
//     bölüm 14). Başarılı olursa clubs/{uid} dokümanını oluşturur, bir
//     kerelik başlangıç kadrosunu seed eder (bkz. SquadRepository — sonraki
//     her ekranın üzerinde çalışabileceği boş olmayan bir kadroya ihtiyacı
//     var) ve doğrudan /tutorial'a değil /club-setup/identity'ye (amblem+
//     forma sihirbazı) yönlendirir — kulüp dokümanı oluşturmak bir
//     auth-state değişikliği tetiklemediği için router'ın redirect
//     korumasının yeniden tetiklenmesine güvenilmez. Faz 20, yer tutucu
//     altın kalkan ikonunun yerine gerçek bir logo görseli ve tam ekran bir
//     arka plan görseli ekledi — ikisi de proje sahibinin sağlayacağı sabit
//     asset yollarından yüklenir (tam dosya adı/boyut için bkz.
//     assets/images/branding/README.md ve assets/images/onboarding/
//     README.md), ikisi de dosya henüz yokken eski yer tutucu görünüme
//     düşen bir `errorBuilder` ile — player_photo.dart'ın
//     PlayerAvatarImage'ı ile aynı Image.asset+errorBuilder dayanıklılık
//     deseni. Arka plan görseli ile form arasında koyu bir gölgeleme
//     (scrim) durur, böylece oraya hangi fotoğraf gelirse gelsin
//     beyaz/altın metin okunaklı kalır.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../../../player/data/squad_repository.dart';
import '../../data/club_setup_repository.dart';

class ClubSetupScreen extends StatefulWidget {
  const ClubSetupScreen({super.key});

  @override
  State<ClubSetupScreen> createState() => _ClubSetupScreenState();
}

class _ClubSetupScreenState extends State<ClubSetupScreen> {
  // EN: Deliberately lazy (`late`) — constructing ClubSetupRepository touches
  //     FirebaseFirestore.instance, which must not happen before Firebase is
  //     initialized (e.g. when this screen is rendered in a widget test that
  //     never actually submits the form).
  // TR: Kasıtlı olarak tembel (`late`) — ClubSetupRepository'yi oluşturmak
  //     FirebaseFirestore.instance'a dokunur; bu, Firebase başlatılmadan önce
  //     olmamalı (örn. bu ekran formu hiç submit etmeyen bir widget testinde
  //     render edildiğinde).
  late final _clubSetupRepository = ClubSetupRepository();
  late final _squadRepository = SquadRepository();
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _clubSetupRepository.createClub(uid: uid, name: _controller.text.trim());
      await _squadRepository.seedStarterSquad(uid);
      if (!mounted) return;
      context.go('/club-setup/identity');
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
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/onboarding/club_setup_background.png',
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const ColoredBox(color: AppColors.background),
            ),
          ),
          // EN/TR: Dark scrim — keeps the form readable over any background
          // photo the project owner adds, without needing to know its
          // colors in advance.
          const Positioned.fill(
            child: ColoredBox(color: Color(0x99000000)),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Image.asset(
                      'assets/images/branding/app_logo.png',
                      height: 72,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.shield, size: 72, color: AppColors.accent),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'club_setup.title'.tr(),
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.textPrimary),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _controller,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'club_setup.name_hint'.tr(),
                        hintStyle: const TextStyle(color: AppColors.textSecondary),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      validator: (value) =>
                          (value == null || value.trim().isEmpty)
                              ? 'club_setup.name_hint'.tr()
                              : null,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isSaving ? null : _submit,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text('club_setup.confirm'.tr()),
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
  }
}
