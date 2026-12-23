// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;

import 'package:collection/collection.dart';

enum PlanFileFault {
  /// It asks for a password.
  locked,

  /// Pictures of text, as from a scanner.
  noText,

  /// Not a PDF, or a damaged one.
  unreadable,
}

class PlanFileProblem implements Exception {
  final PlanFileFault fault;

  const PlanFileProblem(this.fault);

  @override
  String toString() => 'PlanFileProblem: ${fault.name}';
}

/// A letter on a page. [y] is its baseline, down from the top.
typedef Glyph = ({
  String text,
  double left,
  double right,
  double y,
  double size,
});

/// Text that stands together: a cell of a table, or a line of a paragraph.
class TextCell {
  final String text;
  final double left;
  final double right;

  const TextCell(this.text, this.left, this.right);

  double get center => (left + right) / 2;
}

class TextLine {
  final int page;
  final double y;
  final double size;

  /// From left to right.
  final List<TextCell> cells;

  const TextLine({
    required this.page,
    required this.y,
    required this.size,
    required this.cells,
  });
}

/// Puts the letters of a page together, from top to bottom.
List<TextLine> linesOf(Iterable<Glyph> glyphs, {int page = 0}) {
  final rows = <List<Glyph>>[];
  for (final glyph in glyphs.sorted((a, b) => a.y.compareTo(b.y))) {
    final row = rows.lastOrNull;
    if (row != null && glyph.y - row.first.y <= glyph.size * 0.2) {
      row.add(glyph);
    } else {
      rows.add([glyph]);
    }
  }
  return [
    for (final row in rows)
      if (_cellsOf(row) case final cells when cells.isNotEmpty)
        TextLine(
          page: page,
          y: row.first.y,
          size: row.map((glyph) => glyph.size).max,
          cells: cells,
        ),
  ];
}

List<TextCell> _cellsOf(List<Glyph> row) {
  // mergeSort keeps letters without a width in the order they were written.
  mergeSort(row, compare: (a, b) => a.left.compareTo(b.left));
  final cells = <TextCell>[];
  final text = StringBuffer();
  var left = 0.0;
  double? right;
  void end() {
    final written = cleanText(text.toString());
    if (written.isNotEmpty) cells.add(TextCell(written, left, right!));
    text.clear();
    right = null;
  }

  for (final glyph in row) {
    if (glyph.text.isNotEmpty && glyph.text.trim().isEmpty) {
      if (right != null) text.write(' ');
      continue;
    }
    if (right case final before?) {
      final gap = glyph.left - before;
      if (gap > glyph.size * 1.1) {
        end();
      } else if (gap > glyph.size * 0.18) {
        text.write(' ');
      }
    }
    if (right == null) left = glyph.left;
    text.write(glyph.text);
    right = math.max(right ?? glyph.right, glyph.right);
  }
  end();
  return cells;
}

String cleanText(String text) => text
    .replaceAll('\u00AD', '')
    .replaceAll('ﬁ', 'fi')
    .replaceAll('ﬂ', 'fl')
    .replaceAll(RegExp(r'[\s\u00A0\u2000-\u200B\u202F]+'), ' ')
    .trim();
