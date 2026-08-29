// EN: Settings screen. Phase 1 only implements the "Google ile Bağlan" (Link
//     with Google) action that lets a guest account be upgraded to a Google
//     account (project doc section 12.4), so progress survives a reinstall.
//     The rest of the settings screen (language, etc.) is filled in later.
// TR: Ayarlar ekranı. Faz 1 sadece misafir hesabın bir Google hesabına
//     yükseltilmesini sağlayan "Google ile Bağlan" işlevini (proje dokümanı
//     bölüm 12.4) uygular, böylece ilerleme yeniden kurulumda kaybolmaz.
//     Ekranın geri kalanı (dil vb.) sonraki fazlarda doldurulacak.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/providers/auth_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _isLinking = false;

  Future<void> _linkWithGoogle() async {
    final authService = ref.read(authServiceProvider);
    setState(() => _isLinking = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await authService.linkGuestAccountWithGoogle();
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('settings.link_google_success'.tr())),
      );
      setState(() {});
    } catch (_) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('settings.link_google_failed'.tr())),
      );
    } finally {
      if (mounted) setState(() => _isLinking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = FirebaseAuth.instance.currentUser?.isAnonymous ?? false;

    return Scaffold(
      appBar: AppBar(title: Text('settings.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionHeader(icon: Icons.account_circle, text: 'settings.account'.tr()),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: isGuest
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'settings.guest_account_notice'.tr(),
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _isLinking ? null : _linkWithGoogle,
                        child: _isLinking
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text('auth.link_google_account'.tr()),
                      ),
                    ],
                  )
                : Text(
                    FirebaseAuth.instance.currentUser?.email ?? '',
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 24),
            _SectionHeader(icon: Icons.build, text: 'developer.title'.tr()),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
              child: OutlinedButton(
                onPressed: () => context.push('/developer'),
                child: Text('developer.title'.tr()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// EN: Small accent-colored section header (icon + label) matching the
/// visual language established by TacticsScreen's `_SectionHeader` — used
/// above each card on this screen so the account/developer sections read as
/// distinct blocks rather than a flat list.
/// TR: TacticsScreen'in `_SectionHeader`'ının kurduğu görsel dile uyan küçük,
/// vurgu renkli bölüm başlığı (simge + etiket) — bu ekranda her kartın
/// üstünde kullanılır, böylece hesap/geliştirici bölümleri düz bir liste
/// yerine ayrı bloklar olarak okunur.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.accent),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppColors.accent,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}
