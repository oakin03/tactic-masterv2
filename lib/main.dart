// EN: Application entry point. Initializes Firebase, App Check and
//     EasyLocalization before running the root widget.
// TR: Uygulama giriş noktası. Kök widget'ı çalıştırmadan önce Firebase,
//     App Check ve EasyLocalization'ı başlatır.
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // EN: App Check (project doc section 15/Phase 9 — hardening) proves
  //     requests to Firestore come from this actual app, not a script
  //     replaying captured traffic. The debug provider is used in every
  //     build for now since the app isn't on a Play Store release track
  //     yet (Play Integrity, the production provider, needs a signed,
  //     Play-distributed build to attest against) — see
  //     workers/README.md-style setup note in README.md for switching to
  //     Play Integrity once the app is published, and for registering
  //     each debug build's token in the Firebase Console (App Check ->
  //     Apps -> manage debug tokens) so it isn't rejected once
  //     enforcement is turned on for Firestore.
  // TR: App Check (proje dokümanı bölüm 15/Faz 9 — sertleştirme),
  //     Firestore'a giden isteklerin yakalanmış trafiği tekrar oynatan
  //     bir script değil, gerçekten bu uygulamadan geldiğini kanıtlar.
  //     Uygulama henüz bir Play Store yayın kanalında olmadığından (Play
  //     Integrity, production provider'ı, saldırıya karşı doğrulama
  //     yapmak için imzalanmış, Play üzerinden dağıtılmış bir build
  //     ister) şimdilik her build'de debug provider kullanılıyor —
  //     uygulama yayınlandığında Play Integrity'ye geçmek ve enforcement
  //     Firestore için açıldığında reddedilmemesi için her debug build'in
  //     token'ını Firebase Console'a (App Check -> Apps -> manage debug
  //     tokens) kaydetmek için README.md'deki kurulum notuna bakın.
  await FirebaseAppCheck.instance.activate(
    androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
  );

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('tr')],
      path: 'assets/lang',
      fallbackLocale: const Locale('tr'),
      startLocale: const Locale('tr'),
      child: const ProviderScope(child: TacticMasterApp()),
    ),
  );
}
