// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:dart_pdf_reader/dart_pdf_reader.dart';
import 'package:opennutritracker/physiqueos/features/plan_import/domain/page_text.dart';

/// Reads where the text of a PDF stands on its pages. Runs on the phone, and
/// keeps nothing. Throws a [PlanFileProblem] the user can do something about.
Future<List<TextLine>> readPdfText(Uint8List bytes) async {
  try {
    final document = await PDFParser(ByteStream(bytes)).parse();
    if (document.mainTrailer[const PDFName('Encrypt')] != null) {
      throw const PlanFileProblem(PlanFileFault.locked);
    }
    final pages = await (await document.catalog).getPages();
    final lines = <TextLine>[];
    for (var page = 0; page < math.min(pages.pageCount, 100); page++) {
      final reader = _PageReader(document, pages.getPageAtIndex(page));
      lines.addAll(linesOf(await reader.read(), page: page));
    }
    if (lines.isEmpty) throw const PlanFileProblem(PlanFileFault.noText);
    return lines;
  } on PlanFileProblem {
    rethrow;
  } on Object {
    // Whatever the damage is, it must not carry the plan's text into a log.
    throw const PlanFileProblem(PlanFileFault.unreadable);
  }
}

/// a b c d e f of a PDF transformation.
class _Matrix {
  final double a, b, c, d, e, f;

  const _Matrix(this.a, this.b, this.c, this.d, this.e, this.f);

  static const identity = _Matrix(1, 0, 0, 1, 0, 0);

  static _Matrix? of(List<Object?> values) {
    if (values.length != 6 || values.any((value) => value is! num)) return null;
    final [a, b, c, d, e, f] = [
      for (final value in values) (value! as num).toDouble(),
    ];
    return _Matrix(a, b, c, d, e, f);
  }

  /// This one first, then [next].
  _Matrix then(_Matrix next) => _Matrix(
    a * next.a + b * next.c,
    a * next.b + b * next.d,
    c * next.a + d * next.c,
    c * next.b + d * next.d,
    e * next.a + f * next.c + next.e,
    e * next.b + f * next.d + next.f,
  );
}

class _Graphics {
  _Matrix matrix;
  _Font? font;
  double size = 0;
  double charSpace = 0;
  double wordSpace = 0;
  double scale = 1;
  double leading = 0;
  double rise = 0;

  _Graphics(this.matrix);

  _Graphics copy() => _Graphics(matrix)
    ..font = font
    ..size = size
    ..charSpace = charSpace
    ..wordSpace = wordSpace
    ..scale = scale
    ..leading = leading
    ..rise = rise;
}

class _PageReader {
  final PDFDocument _document;
  final PDFPageObjectNode _page;
  final _glyphs = <Glyph>[];
  final _fonts = Map<PDFDictionary, _Font>.identity();

  _PageReader(this._document, this._page);

  Future<List<Glyph>> read() async {
    final box = _page.mediaBox;
    final data = BytesBuilder();
    for (final stream in await _page.contentStreams ?? const []) {
      data
        ..add(await stream.read(_page.objectResolver))
        ..addByte(0x0A);
    }
    // Down from the top left corner, as the page is read.
    final page = _Matrix(1, 0, 0, -1, -box.left, box.top + box.height);
    await _run(
      data.takeBytes(),
      await _document.resolve(_page.getOrInherited(PDFNames.resources)),
      _Graphics(page),
      0,
    );
    return _glyphs;
  }

  Future<PDFDictionary?> _resource(
    PDFDictionary? resources,
    String kind,
    String name,
  ) async {
    final all = await _document.resolve(resources?[PDFName(kind)]);
    if (all is! PDFDictionary) return null;
    final found = await _document.resolve(all[PDFName(name)]);
    return found is PDFDictionary ? found : null;
  }

  Future<PDFStreamObject?> _form(PDFDictionary? resources, String name) async {
    final all = await _document.resolve(resources?[const PDFName('XObject')]);
    if (all is! PDFDictionary) return null;
    final found = await _document.resolve(all[PDFName(name)]);
    return found is PDFStreamObject &&
            found.dictionary[const PDFName('Subtype')] == const PDFName('Form')
        ? found
        : null;
  }

  Future<void> _run(
    Uint8List data,
    PDFDictionary? resources,
    _Graphics start,
    int depth,
  ) async {
    var state = start;
    final saved = <_Graphics>[];
    var text = _Matrix.identity;
    var line = _Matrix.identity;
    final operands = <Object?>[];

    // What a stretch of drawing says, where the letters themselves do not.
    final marked = <String?>[];
    double number(int index) => switch (operands.elementAtOrNull(index)) {
      final num value => value.toDouble(),
      _ => 0,
    };

    void move(double x, double y) =>
        text = line = _Matrix(1, 0, 0, 1, x, y).then(line);

    void show(Object? shown) {
      if (shown is! Uint8List) return;
      final font = state.font;
      if (font == null) return;
      for (final (:code, :length) in font.codesOf(shown)) {
        final width = font.widthOf(code) * state.size;
        final glyph = _Matrix(
          state.scale,
          0,
          0,
          1,
          0,
          state.rise,
        ).then(text).then(state.matrix);
        final height = state.size * math.sqrt(glyph.c.abs2 + glyph.d.abs2);
        // Text that runs across the page only.
        if (glyph.a > 0 && glyph.b.abs() < glyph.a * 0.1 && height > 0) {
          final instead = marked.lastWhereOrNull((said) => said != null);
          // Said once, at its first letter.
          if (instead != null) marked[marked.lastIndexOf(instead)] = '';
          _glyphs.add((
            text: instead ?? font.textOf(code),
            left: glyph.e,
            right: glyph.e + width * glyph.a,
            y: glyph.f,
            size: height,
          ));
        }
        final space = code == 32 && length == 1 ? state.wordSpace : 0;
        final step = (width + state.charSpace + space) * state.scale;
        text = _Matrix(1, 0, 0, 1, step, 0).then(text);
      }
    }

    for (final token in _tokensOf(data)) {
      if (token is! _Operator) {
        operands.add(token);
        continue;
      }
      switch (token.name) {
        case 'q':
          saved.add(state.copy());
        case 'Q':
          if (saved.isNotEmpty) state = saved.removeLast();
        case 'cm':
          state.matrix =
              _Matrix.of(operands)?.then(state.matrix) ?? state.matrix;
        case 'BT':
          text = line = _Matrix.identity;
        case 'Tm':
          text = line = _Matrix.of(operands) ?? line;
        case 'Td':
          move(number(0), number(1));
        case 'TD':
          state.leading = -number(1);
          move(number(0), number(1));
        case 'T*':
          move(0, -state.leading);
        case 'TL':
          state.leading = number(0);
        case 'Tc':
          state.charSpace = number(0);
        case 'Tw':
          state.wordSpace = number(0);
        case 'Tz':
          state.scale = number(0) / 100;
        case 'Ts':
          state.rise = number(0);
        case 'Tf':
          state.size = number(1);
          if (operands.firstOrNull case final _Name name) {
            state.font = await _font(resources, name.name);
          }
        case 'Tj':
          show(operands.lastOrNull);
        case "'":
          move(0, -state.leading);
          show(operands.lastOrNull);
        case '"':
          state
            ..wordSpace = number(0)
            ..charSpace = number(1);
          move(0, -state.leading);
          show(operands.lastOrNull);
        case 'TJ':
          if (operands.lastOrNull case final List<Object?> parts
              when parts is! Uint8List) {
            for (final part in parts) {
              if (part is num) {
                final step = -part / 1000 * state.size * state.scale;
                text = _Matrix(1, 0, 0, 1, step, 0).then(text);
              } else {
                show(part);
              }
            }
          }
        case 'BMC':
          marked.add(null);
        case 'BDC':
          marked.add(switch (operands.lastOrNull) {
            {'ActualText': final Uint8List said} => _saidBy(said),
            _ => null,
          });
        case 'EMC':
          if (marked.isNotEmpty) marked.removeLast();
        case 'Do':
          if (operands.firstOrNull case final _Name name when depth < 8) {
            final form = await _form(resources, name.name);
            if (form == null) break;
            final inner = state.copy();
            final own = await _document.resolve(
              form.dictionary[const PDFName('Matrix')],
            );
            if (own is PDFArray) {
              inner.matrix =
                  _Matrix.of([
                    for (final value in own)
                      value is PDFNumber ? value.toDouble() : null,
                  ])?.then(inner.matrix) ??
                  inner.matrix;
            }
            final formResources = await _document.resolve(
              form.dictionary[PDFNames.resources],
            );
            await _run(
              await form.read(_page.objectResolver),
              formResources is PDFDictionary ? formResources : resources,
              inner,
              depth + 1,
            );
          }
      }
      operands.clear();
    }
  }

  Future<_Font?> _font(PDFDictionary? resources, String name) async {
    final dictionary = await _resource(resources, 'Font', name);
    if (dictionary == null) return null;
    return _fonts[dictionary] ??= await _Font.read(_document, dictionary);
  }
}

String _saidBy(Uint8List text) => text.length > 1 && text[0] == 0xFE
    ? String.fromCharCodes([
        for (var i = 2; i + 1 < text.length; i += 2) text[i] << 8 | text[i + 1],
      ])
    : latin1.decode(text);

extension on double {
  double get abs2 => this * this;
}

class _Font {
  /// How many bytes a letter takes.
  final int bytes;
  final Map<int, String> _text;
  final Map<int, double> _widths;
  final double _otherWidth;

  const _Font(this.bytes, this._text, this._widths, this._otherWidth);

  Iterable<({int code, int length})> codesOf(Uint8List text) sync* {
    for (var i = 0; i + bytes <= text.length; i += bytes) {
      var code = 0;
      for (var j = 0; j < bytes; j++) {
        code = code << 8 | text[i + j];
      }
      yield (code: code, length: bytes);
    }
  }

  String textOf(int code) => _text[code] ?? '';

  /// Of a letter of size 1.
  double widthOf(int code) => _widths[code] ?? _otherWidth;

  static Future<_Font> read(PDFDocument document, PDFDictionary font) async {
    Future<PDFObject?> get(PDFDictionary? from, String key) =>
        document.resolve(from?[PDFName(key)]);
    Future<List<PDFObject?>> list(PDFObject? array) async => [
      if (array is PDFArray)
        for (final item in array) await document.resolve(item),
    ];
    final subtype = await get(font, 'Subtype');
    final composite = subtype == const PDFName('Type0');
    final map = await get(font, 'ToUnicode');
    final toUnicode = map is PDFStreamObject
        ? _readMap(latin1.decode(await _dataOf(document, map)))
        : null;

    final widths = <int, double>{};
    if (composite) {
      final inner =
          (await list(await get(font, 'DescendantFonts'))).firstOrNull
              as PDFDictionary?;
      final entries = await list(await get(inner, 'W'));
      for (var i = 0; i + 1 < entries.length;) {
        final first = (entries[i]! as PDFNumber).toInt();
        final next = entries[i + 1];
        if (next is PDFArray) {
          for (final (index, width) in (await list(next)).indexed) {
            widths[first + index] = _thousandth(width);
          }
          i += 2;
        } else {
          if (i + 2 >= entries.length) break;
          final last = (next! as PDFNumber).toInt();
          for (var code = first; code <= math.min(last, 0xFFFF); code++) {
            widths[code] = _thousandth(entries[i + 2]);
          }
          i += 3;
        }
      }
      final other = await get(inner, 'DW');
      return _Font(
        toUnicode?.bytes ?? 2,
        toUnicode?.text ?? const {},
        widths,
        other is PDFNumber ? _thousandth(other) : 1,
      );
    }

    // A Type 3 font has its own idea of how big a letter is.
    final matrix = await list(await get(font, 'FontMatrix'));
    final unit = subtype == const PDFName('Type3') && matrix.length == 6
        ? (matrix.first! as PDFNumber).toDouble()
        : 0.001;
    final first = await get(font, 'FirstChar');
    for (final (index, width) in (await list(
      await get(font, 'Widths'),
    )).indexed) {
      if (first is PDFNumber && width is PDFNumber) {
        widths[first.toInt() + index] = width.toDouble() * unit;
      }
    }
    final text = {for (var code = 32; code < 256; code++) code: _windows(code)};
    final encoding = await get(font, 'Encoding');
    if (encoding is PDFDictionary) {
      var code = 0;
      for (final item in await list(await get(encoding, 'Differences'))) {
        if (item is PDFNumber) code = item.toInt();
        if (item is PDFName) text[code++] = _glyphName(item.value);
      }
    }
    return _Font(1, {...text, ...?toUnicode?.text}, widths, 0.5);
  }

  static double _thousandth(PDFObject? width) =>
      width is PDFNumber ? width.toDouble() / 1000 : 1;

  static Future<Uint8List> _dataOf(
    PDFDocument document,
    PDFStreamObject stream,
  ) async => stream.read((await document.catalog).resolver);

  static final _blocks = RegExp(
    r'begin(bfchar|bfrange|codespacerange)(.*?)end\1',
    dotAll: true,
  );
  static final _items = RegExp(r'<([0-9A-Fa-f\s]*)>|(\[)|(\])');

  /// The letters of a ToUnicode map.
  static ({int bytes, Map<int, String> text}) _readMap(String map) {
    var bytes = 0;
    final text = <int, String>{};
    for (final block in _blocks.allMatches(map)) {
      final items = [
        for (final item in _items.allMatches(block[2]!))
          item[1]?.replaceAll(RegExp(r'\s'), '') ?? item[0]!,
      ];
      switch (block[1]) {
        case 'codespacerange':
          if (items.isNotEmpty) bytes = math.max(bytes, items[0].length ~/ 2);
        case 'bfchar':
          for (var i = 0; i + 1 < items.length; i += 2) {
            text[int.parse(items[i], radix: 16)] = _utf16(items[i + 1]);
          }
        case 'bfrange':
          for (var i = 0; i + 2 < items.length;) {
            final from = int.parse(items[i], radix: 16);
            final to = math.min(
              int.parse(items[i + 1], radix: 16),
              from + 0xFFFF,
            );
            if (items[i + 2] == '[') {
              final end = items.indexOf(']', i);
              if (end < 0) break;
              for (final (index, item) in items.sublist(i + 3, end).indexed) {
                text[from + index] = _utf16(item);
              }
              i = end + 1;
            } else {
              final units = _utf16(items[i + 2]).codeUnits;
              for (var code = from; code <= to && units.isNotEmpty; code++) {
                text[code] = String.fromCharCodes([
                  ...units.take(units.length - 1),
                  units.last + code - from,
                ]);
              }
              i += 3;
            }
          }
      }
    }
    return (bytes: bytes.clamp(1, 4), text: text);
  }

  static String _utf16(String hex) => String.fromCharCodes([
    for (var i = 0; i + 4 <= hex.length; i += 4)
      int.parse(hex.substring(i, i + 4), radix: 16),
    if (hex.length == 2) int.parse(hex, radix: 16),
  ]);

  static const _from0x80 = '€ ‚ƒ„…†‡ˆ‰Š‹Œ Ž  ‘’“”•–—˜™š›œ žŸ';

  static String _windows(int code) => code >= 0x80 && code < 0xA0
      ? _from0x80[code - 0x80]
      : String.fromCharCode(code);

  static const _names = {
    'space': ' ',
    'period': '.',
    'comma': ',',
    'colon': ':',
    'semicolon': ';',
    'hyphen': '-',
    'minus': '-',
    'endash': '–',
    'emdash': '—',
    'multiply': '×',
    'slash': '/',
    'plus': '+',
    'parenleft': '(',
    'parenright': ')',
    'percent': '%',
    'ampersand': '&',
    'asciitilde': '~',
    'bar': '|',
    'degree': '°',
    'onehalf': '½',
    'onequarter': '¼',
    'threequarters': '¾',
    'bullet': '•',
    'quoteright': '’',
    'quoteleft': '‘',
    'quotesingle': "'",
    'fi': 'fi',
    'fl': 'fl',
    'zero': '0',
    'one': '1',
    'two': '2',
    'three': '3',
    'four': '4',
    'five': '5',
    'six': '6',
    'seven': '7',
    'eight': '8',
    'nine': '9',
  };

  static String _glyphName(String name) {
    if (name.length == 1) return name;
    final code = RegExp(r'^uni([0-9A-F]{4})').firstMatch(name);
    if (code != null) return _utf16(code[1]!);
    return _names[name] ?? '';
  }
}

class _Operator {
  final String name;

  const _Operator(this.name);
}

class _Name {
  final String name;

  const _Name(this.name);
}

/// What a page's drawing instructions consist of: numbers, names, texts as
/// their bytes, lists, maps, and operators.
Iterable<Object?> _tokensOf(Uint8List data) sync* {
  var at = 0;
  bool isSpace(int c) => c <= 32;
  bool isDelimiter(int c) => '()<>[]{}/%'.codeUnits.contains(c);
  final lists = <List<Object?>>[];

  Uint8List text() {
    final out = BytesBuilder();
    var depth = 1;
    while (at < data.length) {
      var c = data[at++];
      if (c == 0x28) depth++;
      if (c == 0x29 && --depth == 0) break;
      if (c == 0x5C && at < data.length) {
        c = data[at++];
        if (c >= 0x30 && c <= 0x37) {
          var value = c - 0x30;
          for (
            var i = 0;
            i < 2 && at < data.length && data[at] >= 0x30 && data[at] <= 0x37;
            i++
          ) {
            value = value * 8 + data[at++] - 0x30;
          }
          c = value & 0xFF;
        } else if (c == 0x0D || c == 0x0A) {
          if (c == 0x0D && at < data.length && data[at] == 0x0A) at++;
          continue;
        } else {
          c = switch (c) {
            0x6E => 0x0A,
            0x72 => 0x0D,
            0x74 => 0x09,
            0x62 => 0x08,
            0x66 => 0x0C,
            _ => c,
          };
        }
      }
      out.addByte(c);
    }
    return out.takeBytes();
  }

  Uint8List hex() {
    final digits = <int>[];
    while (at < data.length && data[at] != 0x3E) {
      final digit = int.tryParse(String.fromCharCode(data[at++]), radix: 16);
      if (digit != null) digits.add(digit);
    }
    at++;
    if (digits.length.isOdd) digits.add(0);
    return Uint8List.fromList([
      for (var i = 0; i < digits.length; i += 2) digits[i] * 16 + digits[i + 1],
    ]);
  }

  while (at < data.length) {
    final c = data[at];
    Object? token;
    if (isSpace(c)) {
      at++;
      continue;
    } else if (c == 0x25) {
      while (at < data.length && data[at] != 0x0A && data[at] != 0x0D) {
        at++;
      }
      continue;
    } else if (c == 0x28) {
      at++;
      token = text();
    } else if (c == 0x3C && at + 1 < data.length && data[at + 1] == 0x3C ||
        c == 0x3E) {
      at += 2;
      if (c == 0x3C) {
        lists.add([]);
        continue;
      }
      if (lists.isEmpty) continue;
      final entries = lists.removeLast();
      token = {
        for (var i = 0; i + 1 < entries.length; i += 2)
          if (entries[i] case final _Name key) key.name: entries[i + 1],
      };
    } else if (c == 0x3C) {
      at++;
      token = hex();
    } else if (c == 0x5B) {
      at++;
      lists.add([]);
      continue;
    } else if (c == 0x5D) {
      at++;
      if (lists.isEmpty) continue;
      token = lists.removeLast();
    } else if (c == 0x7B || c == 0x7D || c == 0x29) {
      at++;
      continue;
    } else {
      final start = at++;
      while (at < data.length && !isSpace(data[at]) && !isDelimiter(data[at])) {
        at++;
      }
      final word = latin1.decode(Uint8List.sublistView(data, start, at));
      if (word.startsWith('/')) {
        token = _Name(word.substring(1));
      } else if (num.tryParse(word) case final value?) {
        token = value;
      } else {
        lists.clear();
        if (word == 'ID') {
          // The picture's bytes, up to an EI between spaces.
          while (at + 3 < data.length &&
              !(isSpace(data[at]) &&
                  data[at + 1] == 0x45 &&
                  data[at + 2] == 0x49 &&
                  isSpace(data[at + 3]))) {
            at++;
          }
          at += 3;
        }
        yield _Operator(word);
        continue;
      }
    }
    if (lists.isEmpty) {
      yield token;
    } else {
      lists.last.add(token);
    }
  }
}
