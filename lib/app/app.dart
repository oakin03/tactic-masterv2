// EN: Root application widget. Wraps the app with Riverpod's ProviderScope
//     and EasyLocalization, and wires up the GoRouter-based navigation. A
//     [router] can be injected (used by widget tests to avoid depending on a
//     real initialized Firebase app); production always uses the default
//     (the real [appRouter]).
// TR: Uygulamanın kök widget'ı. Riverpod ProviderScope ve EasyLocalization ile
//     sarmalar, GoRouter tabanlı navigasyonu bağlar. Bir [router] enjekte
//     edilebilir (widget testlerinde gerçek başlatılmış bir Firebase
//     uygulamasına bağımlı olmamak için kullanılır); production her zaman
//     varsayılanı (gerçek [appRouter]) kullanır.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'router.dart';
import 'theme/app_theme.dart';

class TacticMasterApp extends StatelessWidget {
  const TacticMasterApp({super.key, this.router});

  final GoRouter? router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Tactic Master',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router ?? appRouter,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
    );
  }
}
