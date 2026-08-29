// EN: Shared "HH:MM:SS remaining" ticking label (Faz 18 — used by both the
//     facility-upgrade and training-session real-time timers). Ticks every
//     second purely for display; it does NOT itself finalize anything in
//     Firestore — see facility_repository.dart/training_repository.dart's
//     resolveDue*/rushWith* for why the actual completion is a separate,
//     opportunistic client-side step. Calls [onDue] once, the first time the
//     remaining duration reaches zero, so a caller can trigger that
//     resolution right when the countdown visibly finishes rather than
//     waiting for the next screen visit/periodic poll.
// TR: Paylaşılan "HH:MM:SS kaldı" tikleyen etiket (Faz 18 — hem tesis
//     yükseltme hem antrenman seansı gerçek zamanlı sayaçları tarafından
//     kullanılır). Sadece gösterim için her saniye tikler; kendisi
//     Firestore'da hiçbir şeyi sonlandırmaz — gerçek tamamlamanın neden
//     ayrı, fırsatçı bir client-side adım olduğu için
//     facility_repository.dart/training_repository.dart'ın
//     resolveDue*/rushWith*'ine bakın. Kalan süre sıfıra ulaştığında bir kez
//     [onDue]'yu çağırır, böylece bir çağıran, bir sonraki ekran ziyaretini/
//     periyodik yoklamayı beklemek yerine sonlandırmayı sayaç görünür
//     şekilde bittiği anda tetikleyebilir.
import 'dart:async';

import 'package:flutter/material.dart';

class CountdownTimerText extends StatefulWidget {
  const CountdownTimerText({
    super.key,
    required this.completesAt,
    this.style,
    this.onDue,
  });

  final DateTime completesAt;
  final TextStyle? style;
  final VoidCallback? onDue;

  @override
  State<CountdownTimerText> createState() => _CountdownTimerTextState();
}

class _CountdownTimerTextState extends State<CountdownTimerText> {
  Timer? _timer;
  bool _firedDue = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {});
      if (_remaining <= Duration.zero && !_firedDue) {
        _firedDue = true;
        widget.onDue?.call();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Duration get _remaining {
    final diff = widget.completesAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _remaining;
    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);
    final text = hours > 0
        ? '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}'
        : '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
    return Text(text, style: widget.style); // localization-ok: a clock-format duration, not user-facing prose
  }
}
