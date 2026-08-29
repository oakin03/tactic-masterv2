// EN: Bottom navigation shell wrapping /home and its sibling tabs (Tactics,
//     Fixtures, Club, Shop). Settings is deliberately not a tab — it stays
//     reachable via the gear icon on the Home tab, per the existing Phase 1
//     pattern, since the project doc doesn't call for it in the main nav.
// TR: /home ve kardeş sekmelerini (Taktik, Fikstür, Kulüp, Mağaza) saran alt
//     navigasyon kabuğu. Ayarlar kasıtlı olarak bir sekme değil — mevcut
//     Faz 1 desenine uygun şekilde Ana Sayfa sekmesindeki dişli ikonundan
//     erişilebilir kalır, çünkü proje dokümanı bunu ana navigasyonda
//     istemiyor.
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

const _tabPaths = [
  '/home',
  '/home/tactics',
  '/home/fixtures',
  '/home/club-overview',
  '/home/shop',
];

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.state, required this.child});

  // EN: Taken directly from ShellRoute's builder — simpler and more clearly
  //     correct than re-deriving it via GoRouterState.of(context) inside
  //     this widget.
  // TR: Doğrudan ShellRoute'un builder'ından alınır — bu widget içinde
  //     GoRouterState.of(context) ile yeniden türetmekten daha basit ve
  //     doğruluğu daha açık.
  final GoRouterState state;
  final Widget child;

  int _indexForLocation(String location) {
    // EN: Check from the most specific tab down to '/home' — '/home' is a
    //     string prefix of every other tab path (e.g. '/home/tactics'), so
    //     matching in declared order would make it win for every tab.
    // TR: En spesifik sekmeden '/home'a doğru kontrol et — '/home', diğer
    //     her sekme yolunun (örn. '/home/tactics') bir string öneki
    //     olduğundan, tanımlanma sırasıyla eşleştirmek her sekme için
    //     '/home'un kazanmasına yol açardı.
    for (var i = _tabPaths.length - 1; i > 0; i--) {
      final path = _tabPaths[i];
      if (location == path || location.startsWith('$path/')) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _indexForLocation(state.matchedLocation);

    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) => context.go(_tabPaths[index]),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: 'home.nav.home'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.sports_soccer_outlined),
            selectedIcon: const Icon(Icons.sports_soccer),
            label: 'home.nav.tactics'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: 'home.nav.fixtures'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.shield_outlined),
            selectedIcon: const Icon(Icons.shield),
            label: 'home.nav.club'.tr(),
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront_outlined),
            selectedIcon: const Icon(Icons.storefront),
            label: 'home.nav.shop'.tr(),
          ),
        ],
      ),
    );
  }
}
