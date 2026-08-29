// EN: 6-second intro screen, played on every app launch (project doc section
//     13). Plays assets/videos/intro.mp4 when present; if the video asset is
//     missing or fails to load (e.g. not added to the project yet), falls
//     back to a simple branded splash so development is never blocked. Either
//     way, navigation to /auth always happens after 6 seconds — the router's
//     redirect guard then transparently sends an already-authenticated user
//     straight to the right screen without ever showing the auth UI. The
//     video is scaled with BoxFit.cover (via FittedBox), not a plain
//     AspectRatio — a plain AspectRatio only ever fits the video by
//     shrinking it to whichever dimension is tighter, which letterboxes
//     (visible bars top/bottom or left/right) on any phone whose screen
//     aspect ratio doesn't exactly match the video's, per project owner
//     feedback ("ekranın alt ve üstünde boşluk kalıyor").
// TR: Her açılışta oynayan 6 saniyelik intro ekranı (proje dokümanı bölüm
//     13). Mevcutsa assets/videos/intro.mp4 dosyasını oynatır; video asset'i
//     eksikse veya yüklenemezse (örn. henüz projeye eklenmediyse) basit bir
//     marka splash'ine düşer, geliştirme hiçbir zaman engellenmez. Her
//     durumda 6 saniye sonra /auth'a geçilir — router'ın redirect koruması,
//     zaten giriş yapmış bir kullanıcıyı auth arayüzünü hiç göstermeden
//     doğrudan doğru ekrana yönlendirir. Video, düz bir AspectRatio değil,
//     BoxFit.cover ile (FittedBox üzerinden) ölçeklenir — düz bir
//     AspectRatio, videoyu sadece hangi boyut daha darsa ona küçülterek
//     sığdırır, bu da ekranının en-boy oranı videonunkiyle tam eşleşmeyen
//     herhangi bir telefonda letterbox (üstte/altta ya da solda/sağda
//     görünür boşluk) yaratır — proje sahibinin geri bildirimine göre
//     ("ekranın alt ve üstünde boşluk kalıyor").
import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';

const _introDuration = Duration(seconds: 6);

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  VideoPlayerController? _controller;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();
    _navigationTimer = Timer(_introDuration, _goToAuth);
    _initVideo();
  }

  Future<void> _initVideo() async {
    final controller = VideoPlayerController.asset('assets/videos/intro.mp4');
    try {
      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }
      setState(() => _controller = controller);
      await controller.play();
    } catch (_) {
      controller.dispose();
      // EN: No usable intro video yet — the fallback splash below is shown
      //     instead, and the 6-second timer still fires regardless.
      // TR: Henüz kullanılabilir bir intro videosu yok — aşağıdaki fallback
      //     splash gösterilir, 6 saniyelik zamanlayıcı yine de çalışır.
    }
  }

  void _goToAuth() {
    if (!mounted) return;
    context.go('/auth');
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: controller != null && controller.value.isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: controller.value.size.width,
                    height: controller.value.size.height,
                    child: VideoPlayer(controller),
                  ),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.sports_soccer,
                    size: 96,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'common.app_name'.tr(),
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(color: Colors.white),
                  ),
                ],
              ),
      ),
    );
  }
}
