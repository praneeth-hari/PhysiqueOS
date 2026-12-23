// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:convert';
import 'dart:typed_data';

/// A text on a page, down from its top left corner.
typedef Put = (double x, double y, String text);

/// An invented plan, laid out like one printed from a browser: wrapped cells,
/// a table that goes on on the next page, page numbers, and things that are
/// neither a workout nor a meal.
final List<List<Put>> samplePages = [
  [
    (40, 40, 'My plan'),
    (40, 60, 'Take the vitamins in the evening. Sleep 8 hours, 2 x a week 9.'),
    (45, 100, 'Time'),
    (120, 100, 'What to eat'),
    (386, 100, 'kcal'),
    (428, 100, 'Protein'),
    (477, 100, 'Carbs'),
    (527, 100, 'Fat'),
    ..._meal(120, '6:00-7:00', 'Morning run.', '-', '-', '-', '-'),
    (46, 133, 'am'),
    ..._meal(
      150,
      '8:00 am',
      'Porridge (warm, not',
      '~400-',
      '~20 g',
      '60',
      '8',
    ),
    (120, 163, 'too hot): 80 g oats (~2 cups), over-'),
    (388, 163, '420'),
    (120, 176, 'ripe banana.'),
    (40, 800, 'My plan'),
    (500, 800, 'Page 1 of 2'),
  ],
  [
    (45, 40, 'Time'),
    (120, 40, 'What to eat'),
    (386, 40, 'kcal'),
    (428, 40, 'Protein'),
    (477, 40, 'Carbs'),
    (527, 40, 'Fat'),
    ..._meal(
      60,
      '1:00 pm',
      '200 g rice + 100 g lentils',
      '1,050',
      '40',
      '180',
      '9',
    ),
    ..._meal(80, '7:30 pm', 'Black tea', '~2', '-', '-', '-'),
    ..._meal(100, 'Daily Total', 'Everything', '~1,462', '60', '240', '17'),
    (40, 125, 'Buy rice once a week.'),
    // Weekdays that head a table without exercises.
    (45, 150, 'Mon'),
    (150, 150, 'Tue'),
    (46, 170, 'Rice'),
    (151, 170, 'Pasta'),
    (45, 200, 'Day'),
    (200, 200, 'Exercises (sets x reps)'),
    (520, 200, 'Sets'),
    (46, 220, 'Mon'),
    (202, 220, '1. Squat: 4 x 6-8'),
    (524, 220, '7'),
    (46, 232, 'Legs +'),
    (202, 234, '2. Pendulum squat or leg press'),
    (46, 244, 'Core'),
    (202, 247, '(slow): 3 x 10-12'),
    (46, 270, 'Thu'),
    (202, 270, '1. Zercher carry walk: 2 x 30-45 sec'),
    (524, 270, '9'),
    (46, 282, 'Everything'),
    (202, 284, '2. Lat pulldown: 3 x 8'),
    (46, 310, 'Sun'),
    (202, 310, 'Rest.'),
    (524, 310, '0'),
  ],
];

List<Put> _meal(
  double y,
  String when,
  String food,
  String kcal,
  String protein,
  String carbs,
  String fat,
) => [
  (46, y, when),
  (120, y, food),
  (388, y, kcal),
  (440, y, protein),
  (484, y, carbs),
  (530, y, fat),
];

/// The smallest PDF with [pages], in the font every reader has.
Uint8List pdfOf(List<List<Put>> pages) => pdfWith([
  for (final page in pages)
    [
      'BT /F1 10 Tf',
      for (final (x, y, text) in page)
        '1 0 0 1 $x ${842 - y} Tm (${_escape(text)}) Tj',
      'ET',
    ].join('\n'),
]);

String _escape(String text) => text
    .replaceAllMapped(RegExp(r'[()\\]'), (match) => '\\${match[0]}')
    .replaceAll('–', r'\226')
    .replaceAll('•', r'\225');

/// A PDF of the drawing instructions in [pages]. [font] is object 3.
Uint8List pdfWith(
  List<String> pages, {
  String font =
      '<</Type/Font/Subtype/Type1/BaseFont/Helvetica'
      '/Encoding/WinAnsiEncoding>>',
  List<String> more = const [],
  String trailer = '',
}) {
  final firstPage = 4 + more.length;
  final objects = [
    '<</Type/Catalog/Pages 2 0 R>>',
    '<</Type/Pages/Count ${pages.length}/MediaBox[0 0 595 842]'
        '/Resources<</Font<</F1 3 0 R>>>>'
        '/Kids[${[for (var i = 0; i < pages.length; i++) '${firstPage + 2 * i} 0 R'].join(' ')}]>>',
    font,
    ...more,
    for (final (i, page) in pages.indexed) ...[
      '<</Type/Page/Parent 2 0 R/Contents ${firstPage + 2 * i + 1} 0 R>>',
      stream(page),
    ],
  ];
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[];
  for (final (i, object) in objects.indexed) {
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n$object\nendobj\n');
  }
  final start = out.length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets) {
    out.write('${'$offset'.padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<</Size ${objects.length + 1}/Root 1 0 R$trailer>>\n'
    'startxref\n$start\n%%EOF\n',
  );
  return latin1.encode(out.toString());
}

String stream(String content) =>
    '<</Length ${content.length}>>\nstream\n$content\nendstream';
