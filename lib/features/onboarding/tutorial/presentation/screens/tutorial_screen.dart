// EN: First-time tutorial that walks the user through the app's main menus
//     (project doc section 15). A "Skip" action is always available; either
//     skipping or finishing the last step marks onboarding complete and
//     navigates to /home directly (this write does not emit an auth-state
//     change, so the router's redirect guard would not re-fire on its own).
// TR: Kullanıcıyı uygulamanın ana menülerinde gezdiren ilk kurulum tutorial'ı
//     (proje dokümanı bölüm 15). Her zaman bir "Geç" seçeneği vardır; geçmek
//     veya son adımı bitirmek onboarding'i tamamlanmış olarak işaretler ve
//     doğrudan /home'a yönlendirir (bu yazma bir auth-state değişikliği
//     tetiklemez, dolayısıyla router'ın redirect koruması kendiliğinden
//     tekrar tetiklenmez).
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';

import '../../data/tutorial_repository.dart';

class _TutorialStep {
  const _TutorialStep({
    required this.icon,
    required this.titleKey,
    required this.descriptionKey,
  });

  final IconData icon;
  final String titleKey;
  final String descriptionKey;
}

const _steps = [
  _TutorialStep(
    icon: Icons.sports_soccer,
    titleKey: 'tutorial.steps.tactics.title',
    descriptionKey: 'tutorial.steps.tactics.description',
  ),
  _TutorialStep(
    icon: Icons.stadium,
    titleKey: 'tutorial.steps.match.title',
    descriptionKey: 'tutorial.steps.match.description',
  ),
  _TutorialStep(
    icon: Icons.calendar_month,
    titleKey: 'tutorial.steps.fixtures.title',
    descriptionKey: 'tutorial.steps.fixtures.description',
  ),
  _TutorialStep(
    icon: Icons.storefront,
    titleKey: 'tutorial.steps.shop.title',
    descriptionKey: 'tutorial.steps.shop.description',
  ),
];

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  // EN: Deliberately lazy (`late`) — see the identical note in
  //     ClubSetupScreen for why this can't be an eager field initializer.
  // TR: Kasıtlı olarak tembel (`late`) — bunun neden eager bir field
  //     initializer olamayacağı için ClubSetupScreen'deki aynı nota bakın.
  late final _repository = TutorialRepository();
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isFinishing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _isFinishing) return;

    setState(() => _isFinishing = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _repository.completeOnboarding(uid);
      if (!mounted) return;
      context.go('/home');
    } catch (_) {
      // EN/TR: Without this, a failed write left the button permanently
      // stuck in its loading state with no feedback — see
      // TutorialRepository's header for the real-world case that caused
      // exactly this.
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('common.error_generic'.tr())));
        setState(() => _isFinishing = false);
      }
    }
  }

  void _next() {
    if (_currentPage == _steps.length - 1) {
      _finish();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: _isFinishing ? null : _finish,
            child: Text('tutorial.skip'.tr()),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _steps.length,
              onPageChanged: (index) => setState(() => _currentPage = index),
              itemBuilder: (context, index) {
                final step = _steps[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(step.icon, size: 48, color: AppColors.accent),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        step.titleKey.tr(),
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(color: AppColors.textPrimary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        step.descriptionKey.tr(),
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _steps.length,
              (index) => Container(
                margin: const EdgeInsets.all(4),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index == _currentPage ? AppColors.accent : AppColors.border,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isFinishing ? null : _next,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    _currentPage == _steps.length - 1
                        ? 'tutorial.done'.tr()
                        : 'tutorial.next'.tr(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
