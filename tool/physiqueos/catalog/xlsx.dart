// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

/// The first worksheet of an .xlsx file as rows keyed by the header row.
///
/// Reads only what the catalog sources use: shared, inline and plain values.
/// Rows with no value are left out, and an empty cell has no key.
List<Map<String, String>> readXlsx(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  XmlDocument? part(String name) {
    final file = archive.findFile(name);
    return file == null
        ? null
        : XmlDocument.parse(utf8.decode(file.content as List<int>));
  }

  String text(XmlElement e) => e.descendants
      .whereType<XmlElement>()
      .where((t) => t.name.local == 't')
      // Phonetic hints are not part of the value.
      .where((t) => t.parentElement?.name.local != 'rPh')
      .map((t) => t.innerText)
      .join();

  final shared = [
    for (final si
        in part('xl/sharedStrings.xml')?.rootElement.childElements ??
            const <XmlElement>[])
      text(si),
  ];
  final sheet = part('xl/worksheets/sheet1.xml');
  if (sheet == null) throw const FormatException('no first worksheet');

  final rows = <Map<int, String>>[];
  for (final row in sheet.descendantElements.where(
    (e) => e.name.local == 'row',
  )) {
    final cells = <int, String>{};
    var next = 0;
    for (final cell in row.childElements.where((e) => e.name.local == 'c')) {
      final ref = cell.getAttribute('r');
      final column = ref == null ? next : _column(ref);
      next = column + 1;
      final raw = cell.childElements
          .where((e) => e.name.local == 'v')
          .map((e) => e.innerText)
          .firstOrNull;
      final value = switch (cell.getAttribute('t')) {
        's' => raw == null ? null : shared[int.parse(raw)],
        'inlineStr' => text(cell),
        // An error such as #DIV/0! is not a value.
        'e' => null,
        _ => raw,
      };
      if (value != null && value.trim().isNotEmpty) {
        cells[column] = value.trim();
      }
    }
    if (cells.isNotEmpty) rows.add(cells);
  }
  if (rows.isEmpty) throw const FormatException('the worksheet is empty');
  final header = rows.first;
  return [
    for (final row in rows.skip(1))
      {for (final MapEntry(:key, :value) in row.entries) ?header[key]: value},
  ];
}

/// 'A1' → 0, 'AB7' → 27.
int _column(String ref) {
  var column = 0;
  for (final unit in ref.codeUnits) {
    if (unit < 0x41 || unit > 0x5A) break;
    column = column * 26 + unit - 0x40;
  }
  return column - 1;
}
