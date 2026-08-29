// EN: Central GoRouter route table. Implements the launch-flow auth/
//     onboarding guard from the project doc (section 13): a signed-out user
//     is sent to /auth, a signed-in user without a club to /club-setup, a
//     signed-in user who hasn't finished onboarding to /tutorial, everyone
//     else to /home. The guard re-evaluates on every Firebase Auth state
//     change (refreshListenable); screens that write Firestore data without
//     changing the auth state (club-setup, tutorial) navigate forward
//     explicitly instead of relying on the guard re-firing on its own.
// TR: Merkezi GoRouter rota tablosu. Proje dokümanındaki (bölüm 13) açılış
//     akışı auth/onboarding korumasını uygular: çıkış yapmış kullanıcı
//     /auth'a, kulübü olmayan giriş yapmış kullanıcı /club-setup'a,
//     onboarding'i bitirmemiş kullanıcı /tutorial'a, diğer herkes /home'a
//     yönlendirilir. Koruma her Firebase Auth state değişikliğinde yeniden
//     değerlendirilir (refreshListenable); auth state'ini değiştirmeden
//     Firestore'a yazan ekranlar (club-setup, tutorial) korumanın kendiliğinden
//     tekrar tetiklenmesine güvenmek yerine doğrudan ileri yönlendirme yapar.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../features/achievements/presentation/screens/achievements_screen.dart';
import '../features/club_history_trophies/presentation/screens/club_history_screen.dart';
import '../features/club_identity/presentation/screens/club_identity_setup_screen.dart';
import '../features/club_overview/presentation/screens/club_overview_screen.dart';
import '../features/developer/presentation/screens/developer_screen.dart';
import '../features/facility/presentation/screens/facility_screen.dart';
import '../features/club/presentation/screens/league_overview_screen.dart';
import '../features/fixtures/presentation/screens/fixture_detail_screen.dart';
import '../features/fixtures/presentation/screens/fixtures_screen.dart';
import '../features/home/presentation/screens/home_screen.dart';
import '../features/match/domain/models/match_result.dart';
import '../features/match/domain/models/match_setup.dart';
import '../features/match/live_match/presentation/screens/live_match_screen.dart';
import '../features/match/pre_match/presentation/screens/pre_match_screen.dart';
import '../features/onboarding/auth/presentation/screens/auth_screen.dart';
import '../features/onboarding/club_setup/presentation/screens/club_setup_screen.dart';
import '../features/onboarding/intro/presentation/screens/intro_screen.dart';
import '../features/onboarding/tutorial/presentation/screens/tutorial_screen.dart';
import '../features/season_pass/presentation/screens/season_pass_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/shop/presentation/screens/shop_screen.dart';
import '../features/tactics/domain/models/lineup.dart';
import '../features/tactics/presentation/screens/tactics_screen.dart';
import '../features/tactics/presentation/screens/tactics_settings_screen.dart';
import '../features/tournament/presentation/screens/tournament_screen.dart';
import 'home_shell.dart';

/// EN: Turns a Stream into a Listenable, so GoRouter can re-run its
/// [redirect] callback whenever the Firebase auth state changes.
/// TR: Bir Stream'i Listenable'a çevirir, böylece Firebase auth state
/// değiştiğinde GoRouter [redirect] callback'ini yeniden çalıştırabilir.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// EN: Pure decision function for the auth/onboarding gate, kept separate
/// from Firestore/Firebase calls so it can be unit-tested directly.
/// TR: Auth/onboarding kapısının saf karar fonksiyonu; doğrudan birim testi
/// yazılabilsin diye Firestore/Firebase çağrılarından ayrı tutulur.
String? computeAuthGateRedirect({
  required String currentLocation,
  required bool isSignedIn,
  required bool clubExists,
  required bool onboardingCompleted,
}) {
  if (currentLocation == '/') {
    // EN: The intro screen manages its own 6-second timer and navigates
    //     itself; the gate must not interrupt it.
    // TR: Intro ekranı kendi 6 saniyelik zamanlayıcısını yönetir ve kendi
    //     yönlendirmesini yapar; kapı buna müdahale etmemeli.
    return null;
  }

  if (!isSignedIn) {
    return currentLocation == '/auth' ? null : '/auth';
  }

  if (!clubExists) {
    return currentLocation == '/club-setup' ? null : '/club-setup';
  }

  if (!onboardingCompleted) {
    // EN: /club-setup/identity (the crest+kit wizard) is reached via an
    //     explicit context.go() right after the club document is created
    //     — redirect re-evaluates on every navigation (not just auth
    //     changes), so without this exception it would immediately bounce
    //     that navigation to /tutorial before the wizard ever renders.
    // TR: /club-setup/identity (amblem+forma sihirbazı), kulüp dokümanı
    //     oluşturulduktan hemen sonra açık bir context.go() ile ulaşılır —
    //     redirect her navigasyonda yeniden değerlendirilir (sadece auth
    //     değişikliklerinde değil), bu yüzden bu istisna olmadan sihirbaz
    //     hiç render edilmeden o navigasyonu anında /tutorial'a sekerdi.
    const allowedDuringOnboarding = {'/tutorial', '/club-setup/identity'};
    return allowedDuringOnboarding.contains(currentLocation) ? null : '/tutorial';
  }

  final gatedLocations = {'/auth', '/club-setup', '/club-setup/identity', '/tutorial'};
  return gatedLocations.contains(currentLocation) ? '/home' : null;
}

/// EN: Builds the app router. [auth]/[firestore] can be injected with fakes
/// in tests to avoid depending on a real initialized Firebase app; both
/// default to the real singletons in production (see main.dart).
/// TR: Uygulama router'ını oluşturur. [auth]/[firestore], gerçek başlatılmış
/// bir Firebase uygulamasına bağımlı olmamak için testlerde sahtelerle enjekte
/// edilebilir; ikisi de production'da gerçek singleton'lara varsayılanlanır
/// (bkz. main.dart).
GoRouter buildAppRouter({FirebaseAuth? auth, FirebaseFirestore? firestore}) {
  final firebaseAuth = auth ?? FirebaseAuth.instance;
  final firebaseFirestore = firestore ?? FirebaseFirestore.instance;

  return GoRouter(
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(firebaseAuth.authStateChanges()),
    redirect: (context, state) async {
      if (state.matchedLocation == '/') {
        // EN: Avoid any Firebase/Firestore call while the intro is playing.
        // TR: Intro oynarken hiçbir Firebase/Firestore çağrısından kaçınılır.
        return null;
      }

      final user = firebaseAuth.currentUser;
      var clubExists = false;
      var onboardingCompleted = false;

      if (user != null) {
        final results = await Future.wait([
          firebaseFirestore.collection('clubs').doc(user.uid).get(),
          firebaseFirestore.collection('users').doc(user.uid).get(),
        ]);
        clubExists = results[0].exists;
        onboardingCompleted =
            (results[1].data()?['onboardingCompleted'] as bool?) ?? false;
      }

      return computeAuthGateRedirect(
        currentLocation: state.matchedLocation,
        isSignedIn: user != null,
        clubExists: clubExists,
        onboardingCompleted: onboardingCompleted,
      );
    },
    routes: [
      GoRoute(path: '/', builder: (context, state) => const IntroScreen()),
      GoRoute(
        path: '/auth',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/club-setup',
        builder: (context, state) => const ClubSetupScreen(),
      ),
      // EN: Crest+kit wizard, reached right after club-setup creates the
      //     club. Not nested under /club-setup's GoRoute (GoRouter path
      //     params aside, this is simplest as its own top-level route) but
      //     gated the same way — see computeAuthGateRedirect above.
      // TR: Amblem+forma sihirbazı, club-setup kulübü oluşturduktan hemen
      //     sonra ulaşılır. /club-setup'ın GoRoute'u altına iç içe değil
      //     (GoRouter path parametreleri bir yana, kendi üst seviye rotası
      //     olarak en basiti) ama aynı şekilde korunur — bkz. yukarıdaki
      //     computeAuthGateRedirect.
      GoRoute(
        path: '/club-setup/identity',
        builder: (context, state) => const ClubIdentitySetupScreen(),
      ),
      GoRoute(
        path: '/tutorial',
        builder: (context, state) => const TutorialScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            HomeShell(state: state, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/home/tactics',
            builder: (context, state) => const TacticsScreen(),
          ),
          GoRoute(
            path: '/home/fixtures',
            builder: (context, state) => const FixturesScreen(),
          ),
          GoRoute(
            path: '/home/club-overview',
            builder: (context, state) => const ClubOverviewScreen(),
          ),
          GoRoute(
            path: '/home/club-history',
            builder: (context, state) => const ClubHistoryScreen(),
          ),
          GoRoute(
            path: '/home/shop',
            builder: (context, state) => const ShopScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      // EN: Faz 15 — developer/debug tools. Reachable only via a button
      //     SettingsScreen renders solely in kDebugMode; DeveloperScreen
      //     re-checks kDebugMode itself too (see its header comment).
      // TR: Faz 15 — geliştirici/debug araçları. Sadece SettingsScreen'in
      //     yalnızca kDebugMode'da render ettiği bir butondan ulaşılır;
      //     DeveloperScreen kendisi de kDebugMode'u tekrar kontrol eder
      //     (bkz. başlık yorumu).
      GoRoute(
        path: '/developer',
        builder: (context, state) => const DeveloperScreen(),
      ),
      // EN: Match routes live outside the ShellRoute (no bottom nav bar
      //     during a match, matching the doc's immersive match experience).
      // TR: Maç rotaları ShellRoute'un dışında yaşar (maç sırasında alt
      //     navigasyon çubuğu yok, dokümanın sürükleyici maç deneyimine
      //     uygun).
      GoRoute(
        path: '/home/match/pre',
        builder: (context, state) => const PreMatchScreen(),
      ),
      GoRoute(
        path: '/home/match/live',
        builder: (context, state) =>
            LiveMatchScreen(setup: state.extra! as MatchSetup),
      ),
      GoRoute(
        path: '/home/fixtures/detail',
        builder: (context, state) =>
            FixtureDetailScreen(result: state.extra! as MatchResult),
      ),
      // EN: Faz 10 — tactics settings sub-screen (auto-sub, aggression,
      //     attack/press). Outside the ShellRoute like the routes above:
      //     it's a full-screen editor pushed from TacticsScreen, not a
      //     bottom-nav destination.
      // TR: Faz 10 — taktik ayarları alt ekranı (oto-değişim, sertlik,
      //     hücum/pres). Yukarıdaki rotalar gibi ShellRoute'un dışında:
      //     TacticsScreen'den push edilen tam ekran bir düzenleyici, bir
      //     alt-navigasyon hedefi değil.
      GoRoute(
        path: '/home/tactics/settings',
        builder: (context, state) =>
            TacticsSettingsScreen(lineup: state.extra! as Lineup),
      ),
      // EN: Faz 13 — facility upgrades screen. Outside the ShellRoute like
      //     tactics/settings above: pushed from ClubOverviewScreen, not a
      //     bottom-nav destination of its own.
      // TR: Faz 13 — tesis yükseltme ekranı. Yukarıdaki tactics/settings
      //     gibi ShellRoute'un dışında: ClubOverviewScreen'den push edilir,
      //     kendi başına bir alt-navigasyon hedefi değil.
      GoRoute(
        path: '/home/facilities',
        builder: (context, state) => const FacilityScreen(),
      ),
      // EN: League overview screen (project owner request — "user should
      //     know how far they can progress in the game"): a read-only
      //     ladder of all 20 league tiers and their 1st/2nd place rewards.
      //     Outside the ShellRoute like facilities above: pushed from
      //     ClubOverviewScreen, not a bottom-nav destination of its own.
      // TR: Lig genel bakış ekranı (proje sahibi talebi — "kullanıcı
      //     oyunda nereye kadar ilerleyebileceğini bilmeli"): tüm 20 lig
      //     kademesinin ve 1.lik/2.lik ödüllerinin salt görüntüleme
      //     merdiveni. Yukarıdaki facilities gibi ShellRoute'un dışında:
      //     ClubOverviewScreen'den push edilir, kendi başına bir
      //     alt-navigasyon hedefi değil.
      GoRoute(
        path: '/home/league-overview',
        builder: (context, state) => const LeagueOverviewScreen(),
      ),
      // EN: Faz 14 — season pass screen. Same outside-ShellRoute pattern:
      //     pushed from ShopScreen's "Pass" button.
      // TR: Faz 14 — pass sistemi ekranı. Aynı ShellRoute-dışı desen:
      //     ShopScreen'in "Pass" butonundan push edilir.
      GoRoute(
        path: '/home/season-pass',
        builder: (context, state) => const SeasonPassScreen(),
      ),
      // EN: Achievements ("Başarılar") screen. Same outside-ShellRoute
      //     pattern as facilities/season-pass above: pushed from
      //     ClubOverviewScreen's achievements entry point button, not a
      //     bottom-nav destination of its own.
      // TR: Başarılar ekranı. Yukarıdaki facilities/season-pass gibi aynı
      //     ShellRoute-dışı desen: ClubOverviewScreen'in başarılar giriş
      //     noktası butonundan push edilir, kendi başına bir alt-navigasyon
      //     hedefi değil.
      GoRoute(
        path: '/home/achievements',
        builder: (context, state) => const AchievementsScreen(),
      ),
      // EN: Faz 19 — the online TOURNAMENT (replaces Faz 16's FIFO
      //     matchmaking queue at this exact same route — the project owner
      //     was explicit the old 1-shot-match system should stop being "the"
      //     online mode; see TournamentScreen's header for the full
      //     rationale). Outside the ShellRoute like the match routes above:
      //     not a bottom-nav destination of its own, reached from the home
      //     screen's "Play Online" button.
      // TR: Faz 19 — online TURNUVA (Faz 16'nın FIFO eşleştirme kuyruğunun
      //     yerini aynı bu rotada alır — proje sahibi eski tek seferlik-maç
      //     sisteminin "asıl" online mod olmayı bırakması konusunda açıktı;
      //     tam gerekçe için TournamentScreen'in başlığına bakın). Yukarıdaki
      //     maç rotaları gibi ShellRoute'un dışında: kendi başına bir
      //     alt-navigasyon hedefi değil, ana sayfanın "Online Oyna"
      //     butonundan ulaşılır.
      GoRoute(
        path: '/home/online-match',
        builder: (context, state) => const TournamentScreen(),
      ),
    ],
  );
}

final appRouter = buildAppRouter();
