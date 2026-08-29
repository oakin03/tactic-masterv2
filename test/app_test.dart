// EN: App-level smoke test. Verifies that TacticMasterApp boots, wires
//     EasyLocalization correctly and renders its (injected, Firebase-free)
//     router's initial screen end-to-end.
// TR: Uygulama seviyesinde duman (smoke) testi. TacticMasterApp'in
//     açıldığını, EasyLocalization'ı doğru bağladığını ve (enjekte edilen,
//     Firebase'siz) router'ının ilk ekranını baştan sona render ettiğini
//     doğrular.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tactic_master/app/app.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('renders the router initial screen with a localized string',
      (tester) async {
    final testRouter = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              Scaffold(body: Center(child: Text('home.title'.tr()))),
        ),
      ],
    );

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('tr')],
        path: 'assets/lang',
        fallbackLocale: const Locale('tr'),
        startLocale: const Locale('tr'),
        child: ProviderScope(
          child: TacticMasterApp(router: testRouter),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ana Sayfa'), findsOneWidget);
  });
}
