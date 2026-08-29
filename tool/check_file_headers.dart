// EN: CI check enforcing the project convention that every Dart source file
//     under lib/ starts with a bilingual (EN + TR) header comment explaining
//     the file's purpose. Run via `dart run tool/check_file_headers.dart`.
// TR: lib/ altındaki her Dart dosyasının, dosyanın amacını açıklayan ikili
//     (İngilizce + Türkçe) bir başlık yorumuyla başlaması kuralını denetleyen
//     CI kontrolü. `dart run tool/check_file_headers.dart` ile çalıştırılır.
import 'dart:io';

void main() {
  final libDir = Directory('lib');
  if (!libDir.existsSync()) {
    stdout.writeln('lib/ directory not found, nothing to check.');
    return;
  }

  final generatedSuffixes = ['.g.dart', '.freezed.dart'];
  final violations = <String>[];

  for (final entity in libDir.listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    if (generatedSuffixes.any((suffix) => entity.path.endsWith(suffix))) {
      continue;
    }

    final lines = entity.readAsLinesSync();
    // EN: Collect the leading comment block (any length), not just the first
    //     few lines — long bilingual headers can span 15+ lines.
    // TR: Sadece ilk birkaç satırı değil, baştaki yorum bloğunun tamamını
    //     (herhangi bir uzunlukta) topla — uzun ikili başlıklar 15+ satır
    //     sürebilir.
    final headerLines = <String>[];
    for (final line in lines) {
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('//') || trimmed.isEmpty) {
        headerLines.add(line);
      } else {
        break;
      }
    }

    final hasEnglishHeader =
        headerLines.any((line) => line.trimLeft().startsWith('// EN:'));
    final hasTurkishHeader =
        headerLines.any((line) => line.trimLeft().startsWith('// TR:'));

    if (!hasEnglishHeader || !hasTurkishHeader) {
      violations.add(entity.path);
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln(
      'Missing bilingual (// EN: / // TR:) file header comment in:',
    );
    for (final path in violations) {
      stderr.writeln('  - $path');
    }
    exit(1);
  }

  stdout.writeln('All lib/ files have the required bilingual header.');
}
