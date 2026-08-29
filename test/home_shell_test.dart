// EN: Widget test for HomeShell's bottom nav tab highlighting. Regression
//     test for a real bug: '/home' is a string prefix of every other tab
//     path (e.g. '/home/tactics'), so naive prefix matching in declared
//     order always resolved to the Home tab regardless of which tab was
//     actually showing.
// TR: HomeShell'in alt navigasyon sekme vurgulaması için widget testi.
//     Gerçek bir hata için regresyon testi: '/home', diğer her sekme
//     yolunun (örn. '/home/tactics') bir string öneki olduğundan, tanımlanma
//     sırasıyla saf önek eşleştirmesi hangi sekme gerçekte gösteriliyor
//     olursa olsun her zaman Ana Sayfa sekmesine çözülüyordu.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tactic_master/app/home_shell.dart';

Future<NavigationBar> _pumpShellAndFindNavBar(
  WidgetTester tester,
  String initialLocation,
) async {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      ShellRoute(
        builder: (context, state, child) => HomeShell(state: state, child: child),
        routes: [
          GoRoute(path: '/home', builder: (context, state) => const Text('HOME')),
          GoRoute(
            path: '/home/tactics',
            builder: (context, state) => const Text('TACTICS'),
          ),
          GoRoute(
            path: '/home/fixtures',
            builder: (context, state) => const Text('FIXTURES'),
          ),
          GoRoute(
            path: '/home/club-overview',
            builder: (context, state) => const Text('CLUB'),
          ),
          GoRoute(path: '/home/shop', builder: (context, state) => const Text('SHOP')),
        ],
      ),
    ],
  );

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('tr')],
      path: 'assets/lang',
      fallbackLocale: const Locale('tr'),
      startLocale: const Locale('tr'),
      child: MaterialApp.router(routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();

  return tester.widget<NavigationBar>(find.byType(NavigationBar));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('highlights Home when on /home', (tester) async {
    final navBar = await _pumpShellAndFindNavBar(tester, '/home');
    expect(navBar.selectedIndex, 0);
  });

  testWidgets('highlights Tactics when on /home/tactics (not Home)',
      (tester) async {
    final navBar = await _pumpShellAndFindNavBar(tester, '/home/tactics');
    expect(navBar.selectedIndex, 1);
  });

  testWidgets('highlights Fixtures when on /home/fixtures', (tester) async {
    final navBar = await _pumpShellAndFindNavBar(tester, '/home/fixtures');
    expect(navBar.selectedIndex, 2);
  });

  testWidgets('highlights Club when on /home/club-overview', (tester) async {
    final navBar = await _pumpShellAndFindNavBar(tester, '/home/club-overview');
    expect(navBar.selectedIndex, 3);
  });

  testWidgets('highlights Shop when on /home/shop', (tester) async {
    final navBar = await _pumpShellAndFindNavBar(tester, '/home/shop');
    expect(navBar.selectedIndex, 4);
  });
}
