// EN: CI check that flags hardcoded UI string literals passed directly to
//     Text(...) widgets instead of going through the JSON-based localization
//     system (e.g. 'home.title'.tr()). This is a heuristic, not a full parser
//     — it scans a small sliding window of lines to also catch the common
//     multi-line formatting case (`Text(` and the literal on separate lines),
//     and may need a manual `// localization-ok` escape comment on a line for
//     rare legitimate exceptions (e.g. a raw number formatted at runtime).
//     Run via `dart run tool/check_hardcoded_strings.dart`.
// TR: Text(...) widget'larına doğrudan geçirilen, JSON tabanlı lokalizasyon
//     sistemi (örn. 'home.title'.tr()) üzerinden geçmeyen sabit UI string
//     literallerini yakalayan CI kontrolü. Tam bir parser değil, sezgisel bir
//     kontroldür — yaygın çok satırlı biçimlendirme durumunu (`Text(` ve
//     literalin ayrı satırlarda olması) da yakalamak için küçük bir satır
//     penceresi tarar; nadir meşru istisnalar için satıra
//     `// localization-ok` yorumu eklenerek atlanabilir.
//     `dart run tool/check_hardcoded_strings.dart` ile çalıştırılır.
import 'dart:io';

final _textCallStart = RegExp(r'''Text(?:\.rich)?\(\s*$''');
final _textCallWithLiteral = RegExp(r'''Text(?:\.rich)?\(\s*['"]''');
final _leadingLiteral = RegExp(r'''^\s*['"]''');

const _windowSize = 3;

void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    stdout.writeln('lib/ directory not found, nothing to check.');
    return;
  }

  final violations = <String>[];

  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    if (entity.path.endsWith('.g.dart') ||
        entity.path.endsWith('.freezed.dart')) {
      continue;
    }

    final lines = entity.readAsLinesSync();
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.contains('// localization-ok')) continue;

      final sameLineHit = _textCallWithLiteral.hasMatch(line);
      final multiLineHit = _textCallStart.hasMatch(line) &&
          i + 1 < lines.length &&
          _leadingLiteral.hasMatch(lines[i + 1]);

      if (!sameLineHit && !multiLineHit) continue;

      final windowEnd = (i + _windowSize).clamp(0, lines.length);
      final window = lines.sublist(i, windowEnd).join('\n');
      if (window.contains('.tr(') || window.contains('// localization-ok')) {
        continue;
      }

      violations.add('${entity.path}:${i + 1}: ${line.trim()}');
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln(
      'Found hardcoded UI string(s) not routed through localization (.tr()):',
    );
    for (final v in violations) {
      stderr.writeln('  - $v');
    }
    exit(1);
  }

  stdout.writeln('No hardcoded UI strings found.');
}
