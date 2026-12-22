// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.
//
// Seam B6: writes the PhysiqueOS name into the app's ARB files. Every
// user-facing string (a top-level value, not an `@key` metadata block)
// that says "OpenNutriTracker" says "PhysiqueOS" instead, in every
// language. Keys, metadata and formatting are left as they are.
//
// Re-run it after every upstream sync, then `just gen_l10n`:
//        dart run tool/physiqueos/rebrand_arb.dart
//        ... --check   change nothing; exit 1 if a file still needs it
//
// Pure Dart (no Flutter imports), so `dart run` can execute it.
import 'dart:io';

const upstreamName = 'OpenNutriTracker';
const physiqueOSName = 'PhysiqueOS';

/// A top-level ARB entry whose value is a string: two-space indent, a key
/// that is not `@` metadata, then the JSON string value.
final _topLevelStringEntry = RegExp(r'^(  "[^"@][^"]*":\s*)(".*)$');

/// [arb] with the upstream name replaced in every top-level string value.
String rebrandArb(String arb) {
  final lines = arb.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final m = _topLevelStringEntry.firstMatch(lines[i]);
    if (m == null) continue;
    lines[i] =
        m.group(1)! + m.group(2)!.replaceAll(upstreamName, physiqueOSName);
  }
  return lines.join('\n');
}

/// The ARB files under [l10nDir], sorted by path.
List<File> arbFiles(Directory l10nDir) =>
    l10nDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.arb'))
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));

void main(List<String> args) {
  final l10nDir = Directory('lib/l10n');
  if (!l10nDir.existsSync()) {
    stderr.writeln('Run from the repository root.');
    exit(2);
  }
  final check = args.contains('--check');
  final pending = <String>[];
  for (final file in arbFiles(l10nDir)) {
    final before = file.readAsStringSync();
    final after = rebrandArb(before);
    if (after == before) continue;
    pending.add(file.path);
    if (!check) file.writeAsStringSync(after);
  }
  if (check && pending.isNotEmpty) {
    stderr.writeln('Not rebranded (run tool/physiqueos/rebrand_arb.dart):');
    pending.forEach(stderr.writeln);
    exit(1);
  }
  stdout.writeln(
    check
        ? 'ARB files are rebranded.'
        : 'Rebranded ${pending.length} ARB file(s).',
  );
}
