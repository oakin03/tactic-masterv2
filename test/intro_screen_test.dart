// EN: Widget test for IntroScreen. The video asset isn't bundled in the test
//     environment, so this also verifies the branded fallback splash renders,
//     and that the screen navigates to /auth after the 6-second timer fires
//     even though the video never loads. Uses the real TacticMasterApp (with
//     an injected, Firebase-free router) so localization is wired exactly as
//     in production.
// TR: IntroScreen için widget testi. Test ortamında video asset'i mevcut
//     olmadığından, marka fallback splash'inin render edildiğini ve video
//     hiç yüklenmese bile 6 saniyelik zamanlayıcı ateşlendiğinde ekranın
//     /auth'a yönlendirdiğini doğrular. Lokalizasyonun production'daki gibi
//     kurulması için gerçek TacticMasterApp'i (enjekte edilen, Firebase'siz
//     bir router ile) kullanır.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tactic_master/app/app.dart';
import 'package:tactic_master/features/onboarding/intro/presentation/screens/intro_screen.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('shows fallback splash then navigates to /auth after 6s',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const IntroScreen()),
        GoRoute(
          path: '/auth',
          builder: (context, state) => const Scaffold(body: Text('AUTH')),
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

    // EN: Video asset load fails immediately in the test environment, and
    //     EasyLocalization needs a settle cycle to finish loading tr.json —
    //     after that, the fallback branding should be visible.
    // TR: Test ortamında video asset yüklemesi anında başarısız olur ve
    //     EasyLocalization'ın tr.json yüklemesini bitirmesi için bir settle
    //     döngüsü gerekir — bundan sonra fallback marka görseli görünür
    //     olmalı.
    await tester.pumpAndSettle();
    expect(find.text('Tactic Master'), findsOneWidget);
    expect(find.text('AUTH'), findsNothing);

    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();

    expect(find.text('AUTH'), findsOneWidget);
  });
}
