// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:ui';

import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';

/// Our own drawing of a body, in a space of [size]. Half of it is written
/// down, as distances from the middle and from the top; the other half mirrors
/// it. A curve goes through the points.
class BodyFigure {
  static const size = Size(200, 440);

  final Path outline;

  /// Parts that are no muscle of the map, for the look only.
  final Path details;
  final Map<Muscle, Path> muscles;

  BodyFigure._(
    _Shape outline,
    List<_Shape> details,
    Map<Muscle, List<_Shape>> muscles,
  ) : outline = _closed([
        for (final (x, y) in outline) (_middle + x, y),
        for (final (x, y) in outline.reversed.skip(1).take(outline.length - 2))
          (_middle - x, y),
      ]),
      details = _bothSides(details),
      muscles = {
        for (final MapEntry(:key, :value) in muscles.entries)
          key: _bothSides(value),
      };

  static final front = BodyFigure._(_frontOutline, _frontDetails, _front);
  static final back = BodyFigure._(_backOutline, const [], _back);
  static final head = Path()
    ..addOval(
      Rect.fromCenter(center: const Offset(_middle, 29), width: 34, height: 46),
    );

  static const _middle = 100.0;

  /// The muscle at [point], or the nearest one a finger may have meant.
  Muscle? at(Offset point) {
    for (final distance in const [0.0, 4.0, 8.0]) {
      for (final step in const [
        Offset.zero,
        Offset(1, 0),
        Offset(-1, 0),
        Offset(0, 1),
        Offset(0, -1),
      ]) {
        for (final MapEntry(:key, :value) in muscles.entries) {
          if (value.contains(point + step * distance)) return key;
        }
      }
    }
    return null;
  }

  static Path _bothSides(List<_Shape> shapes) {
    final path = Path();
    for (final shape in shapes) {
      for (final side in const [1, -1]) {
        path.addPath(
          _closed([for (final (x, y) in shape) (_middle + side * x, y)]),
          Offset.zero,
        );
      }
    }
    return path;
  }

  /// A smooth closed line through [points].
  static Path _closed(_Shape points) {
    const bend = 0.16;
    final n = points.length;
    final path = Path()..moveTo(points[0].$1, points[0].$2);
    for (var i = 0; i < n; i++) {
      final (ax, ay) = points[(i - 1 + n) % n];
      final (bx, by) = points[i];
      final (cx, cy) = points[(i + 1) % n];
      final (dx, dy) = points[(i + 2) % n];
      path.cubicTo(
        bx + (cx - ax) * bend,
        by + (cy - ay) * bend,
        cx - (dx - bx) * bend,
        cy - (dy - by) * bend,
        cx,
        cy,
      );
    }
    return path..close();
  }
}

typedef _Shape = List<(double, double)>;

const _Shape _frontOutline = [
  (0, 46),
  (11, 46),
  (12.5, 61),
  (23, 69.5),
  (40, 75),
  (52, 85),
  (57, 102),
  (59, 125),
  (63, 150),
  (70, 170),
  (71, 188),
  (71, 210),
  (76, 224),
  (77, 240),
  (72, 254),
  (66, 250),
  (63, 230),
  (63, 212),
  (57, 186),
  (51, 166),
  (48, 150),
  (44, 128),
  (41, 110),
  (41, 122),
  (38, 142),
  (32, 162),
  (32, 178),
  (38, 198),
  (43, 222),
  (43, 255),
  (39, 285),
  (33, 308),
  (33, 324),
  (36, 346),
  (34, 366),
  (27, 394),
  (24, 412),
  (29, 427),
  (25, 434),
  (13, 434),
  (11, 424),
  (12, 410),
  (10, 392),
  (8, 362),
  (8, 340),
  (11, 320),
  (11, 304),
  (7, 268),
  (3, 232),
  (0, 217),
];

const _Shape _backOutline = [
  (0, 46),
  (11, 46),
  (12.5, 61),
  (23, 69.5),
  (40, 75),
  (52, 85),
  (57, 102),
  (59, 125),
  (63, 150),
  (70, 170),
  (71, 188),
  (71, 210),
  (76, 224),
  (77, 240),
  (72, 254),
  (66, 250),
  (63, 230),
  (63, 212),
  (57, 186),
  (51, 166),
  (48, 150),
  (44, 128),
  (41, 110),
  (41, 122),
  (38, 142),
  (32, 162),
  (32, 178),
  (38, 198),
  (43, 222),
  (43, 255),
  (39, 285),
  (33, 308),
  (33, 324),
  (36, 346),
  (34, 366),
  (27, 394),
  (24, 412),
  (29, 427),
  (25, 434),
  (13, 434),
  (11, 424),
  (12, 410),
  (10, 392),
  (8, 362),
  (8, 340),
  (11, 320),
  (11, 304),
  (7, 268),
  (4, 240),
  (0, 236),
];

const _frontDetails = <_Shape>[
  [(4, 222), (12, 214), (12, 236), (10, 258), (7.5, 250)],
  [(13, 312), (22, 310), (31, 312), (30, 322), (22, 326), (13, 322)],
  [(16, 332), (25, 332), (25, 360), (22, 396), (17, 396), (16, 364)],
];

const _front = <Muscle, List<_Shape>>{
  Muscle.upperBack: [
    [(12, 64), (21, 71), (34, 75.5), (23, 78), (12, 75.5)],
  ],
  Muscle.chest: [
    [
      (2, 85),
      (17, 79.5),
      (33, 81),
      (38, 93),
      (39, 104),
      (32, 113),
      (18, 117),
      (3, 112),
    ],
  ],
  Muscle.frontDelts: [
    [(36, 78), (46, 81), (49, 93), (46, 104), (41, 103), (39, 90)],
  ],
  Muscle.sideDelts: [
    [(48, 82), (54, 90), (56, 104), (53, 116), (49, 106), (51, 94)],
  ],
  Muscle.biceps: [
    [(43, 108), (49, 109), (53, 125), (52, 146), (47, 140), (44, 124)],
  ],
  Muscle.triceps: [
    [(54, 119), (57.5, 130), (60, 147), (56, 146), (55, 132)],
  ],
  Muscle.forearms: [
    [
      (49, 150),
      (55, 149),
      (60, 165),
      (63, 190),
      (65, 208),
      (63, 208),
      (58, 186),
      (52, 166),
    ],
    [
      (57, 150),
      (62, 154),
      (69, 172),
      (69, 190),
      (69, 208),
      (67, 208),
      (65, 188),
      (61, 164),
    ],
  ],
  Muscle.abs: [
    [(1.6, 120), (13, 120), (14.5, 126), (13, 132), (1.6, 132)],
    [(1.6, 135), (14, 135), (15, 142), (14, 148), (1.6, 148)],
    [(1.6, 151), (14, 151), (15, 158), (14, 165), (1.6, 165)],
    [(1.6, 168), (14.5, 168), (15, 180), (9, 200), (1.6, 210)],
  ],
  Muscle.obliques: [
    [
      (17, 121),
      (27, 117),
      (38, 116),
      (37, 135),
      (31, 158),
      (30.5, 178),
      (33, 190),
      (24, 196),
      (17.5, 184),
      (17, 150),
    ],
  ],
  Muscle.quads: [
    [
      (35, 203),
      (41, 225),
      (41, 256),
      (37, 284),
      (32, 298),
      (28, 278),
      (29, 240),
    ],
    [
      (20, 208),
      (30, 206),
      (27.5, 240),
      (26, 275),
      (23, 294),
      (18, 284),
      (14, 255),
      (15, 226),
    ],
    [(11, 262), (16, 284), (22, 299), (19, 308), (13, 304), (10, 284)],
  ],
  Muscle.calves: [
    [(10, 328), (13, 342), (14, 366), (12, 384), (9.5, 362), (9.3, 342)],
    [(31, 328), (34.5, 346), (32.5, 366), (26, 392), (26, 364), (29, 346)],
  ],
};

const _back = <Muscle, List<_Shape>>{
  Muscle.upperBack: [
    [
      (1.5, 58),
      (6, 57),
      (11, 65),
      (21, 71),
      (33, 75),
      (33, 80),
      (24, 90),
      (17, 110),
      (8, 134),
      (1.5, 146),
    ],
    [(25, 92), (35, 89), (41, 102), (32, 104), (20, 108)],
  ],
  Muscle.rearDelts: [
    [(36, 77), (46, 81), (51, 92), (47, 104), (41, 99), (37, 88)],
  ],
  Muscle.sideDelts: [
    [(49, 83), (54, 90), (57, 104), (54, 113), (50, 105), (53, 94)],
  ],
  Muscle.lats: [
    [
      (19, 111),
      (31, 107),
      (40.5, 107),
      (40, 124),
      (36, 142),
      (29, 155),
      (17, 163),
      (9, 158),
      (7, 142),
      (14, 124),
    ],
  ],
  Muscle.lowerBack: [
    [
      (1.5, 150),
      (6, 152),
      (9, 163),
      (18, 167),
      (22, 180),
      (17, 192),
      (1.5, 198),
    ],
  ],
  Muscle.obliques: [
    [(21, 166), (31, 158), (31, 178), (35, 191), (26, 192), (24, 180)],
  ],
  Muscle.triceps: [
    [(43, 108), (48, 107), (50, 122), (50, 146), (47, 140), (44, 124)],
    [(51, 109), (55, 116), (59, 130), (61, 148), (54, 148), (52.5, 130)],
  ],
  Muscle.forearms: [
    [
      (49, 151),
      (55, 151),
      (60, 165),
      (63, 190),
      (65, 208),
      (63, 208),
      (58, 186),
      (52, 166),
    ],
    [
      (57, 152),
      (62, 154),
      (69, 172),
      (69, 190),
      (69, 208),
      (67, 208),
      (65, 188),
      (61, 164),
    ],
  ],
  Muscle.glutes: [
    [
      (1.5, 202),
      (15, 195),
      (29, 194),
      (39, 205),
      (41, 222),
      (34, 234),
      (18, 238),
      (4, 234),
      (1.5, 222),
    ],
  ],
  Muscle.hamstrings: [
    [
      (24, 241),
      (35, 237),
      (41, 232),
      (41, 256),
      (37, 284),
      (32, 306),
      (28, 304),
      (25, 275),
    ],
    [
      (5, 238),
      (14, 241),
      (22, 241),
      (22.5, 272),
      (19, 300),
      (13, 310),
      (11, 290),
      (8, 262),
    ],
  ],
  Muscle.calves: [
    [(23, 318), (31, 322), (35, 346), (32, 364), (26, 373), (22, 358)],
    [(12, 322), (20.5, 318), (20.5, 358), (17, 374), (11, 366), (9.5, 342)],
    [
      (12, 374),
      (18, 379),
      (25, 378),
      (31, 371),
      (26, 394),
      (21, 404),
      (15, 404),
    ],
  ],
};
