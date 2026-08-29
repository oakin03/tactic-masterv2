// EN: Widget test for ClubSetupScreen's form validation (project doc section
//     14 — the club name must be non-empty). Only exercises the validation
//     path, which runs before any Firebase call is made. Uses the real
//     TacticMasterApp (with an injected, Firebase-free router) so
//     localization is wired exactly as in production.
// TR: ClubSetupScreen'in form doğrulaması için widget testi (proje dokümanı
//     bölüm 14 — kulüp adı boş olamaz). Sadece herhangi bir Firebase
//     çağrısından önce çalışan doğrulama yolunu test eder. Lokalizasyonun
//     production'daki gibi kurulması için gerçek TacticMasterApp'i (enjekte
//     edilen, Firebase'siz bir router ile) kullanır.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tactic_master/app/app.dart';
import 'package:tactic_master/features/onboarding/club_setup/presentation/screens/club_setup_screen.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('shows a validation error when submitting an empty club name',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const ClubSetupScreen(),
        ),
      ],
    );

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('tr')],
        path: 'assets/lang',
        fallbackLocale: const Locale('tr'),
        startLocale: const Locale('tr'),
        child: ProviderScope(child: TacticMasterApp(router: router)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Devam Et'));
    await tester.pump();

    expect(find.text('Kulüp adı'), findsWidgets);
  });
}
