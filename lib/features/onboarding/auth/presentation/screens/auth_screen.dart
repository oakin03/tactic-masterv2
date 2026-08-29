// EN: Sign-in screen. Shows the primary "Continue with Google Play" button
//     and a smaller "Continue as guest" text link below it, per project doc
//     section 12.1. Navigation onward happens automatically via the router's
//     redirect guard once the auth state stream updates.
// TR: Giriş ekranı. Proje dokümanı bölüm 12.1'e göre büyük "Google Play ile
//     Devam Et" butonunu ve altında küçük "Misafir olarak devam et" yazısını
//     gösterir. Auth state stream'i güncellenince yönlendirme, router'ın
//     redirect korumasıyla otomatik gerçekleşir.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tactic_master/app/theme/app_colors.dart';
import 'package:tactic_master/core/providers/auth_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _handle(Future<void> Function() action) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      await action();
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'auth.sign_in_failed'.tr());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = ref.read(authServiceProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 128,
                height: 128,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sports_soccer, size: 72, color: AppColors.accent),
              ),
              const SizedBox(height: 48),
              if (_isLoading) const CircularProgressIndicator(color: AppColors.accent),
              if (!_isLoading) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () =>
                        _handle(authService.continueWithGoogle),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text('auth.continue_with_google'.tr()),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => _handle(authService.continueAsGuest),
                  child: Text('auth.continue_as_guest'.tr()),
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
