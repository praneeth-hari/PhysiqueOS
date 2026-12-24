// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:ui';

import 'package:opennutritracker/physiqueos/features/workouts/domain/muscle.dart';

/// A body from one side: a picture, and where each muscle is on it, in the
/// picture's space of [size]. Half of a muscle is written down, as distances
/// from the middle and from the top; the other half mirrors it. A curve goes
/// through the points.
class BodyFigure {
  static const size = Size(1110, 1880);

  /// The picture the muscles lie on.
  final String picture;
  final Map<Muscle, Path> muscles;

  BodyFigure._(this.picture, Map<Muscle, List<_Shape>> muscles)
    : muscles = {
        for (final MapEntry(:key, :value) in muscles.entries)
          key: _bothSides(value),
      };

  static final front = BodyFigure._(
    'assets/physiqueos/body/front.webp',
    _front,
  );
  static final back = BodyFigure._('assets/physiqueos/body/back.webp', _back);

  static const _middle = 555.0;

  /// The muscle at [point], or the nearest one a finger may have meant.
  Muscle? at(Offset point) {
    for (final distance in const [0.0, 20.0, 40.0]) {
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
          _closed([for (final (x, y) in shape) (_middle - side * x, y)]),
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

const _front = <Muscle, List<_Shape>>{
  Muscle.upperBack: [
    [
      (72, 288),
      (66, 338),
      (90, 348),
      (130, 349),
      (180, 346),
      (135, 318),
      (95, 296),
    ],
  ],
  Muscle.chest: [
    [
      (6, 382),
      (50, 366),
      (105, 376),
      (148, 405),
      (182, 452),
      (196, 490),
      (180, 525),
      (140, 554),
      (90, 560),
      (42, 548),
      (6, 520),
    ],
  ],
  Muscle.frontDelts: [
    [
      (198, 356),
      (140, 361),
      (155, 392),
      (180, 430),
      (208, 468),
      (232, 492),
      (255, 502),
      (250, 455),
      (230, 400),
    ],
  ],
  Muscle.sideDelts: [
    [
      (218, 358),
      (252, 375),
      (280, 405),
      (298, 450),
      (299, 490),
      (291, 525),
      (280, 529),
      (264, 500),
      (256, 445),
      (235, 390),
    ],
  ],
  Muscle.biceps: [
    [
      (250, 509),
      (218, 500),
      (201, 520),
      (199, 575),
      (210, 622),
      (235, 662),
      (260, 682),
      (288, 678),
      (305, 640),
      (299, 590),
      (279, 542),
    ],
  ],
  Muscle.triceps: [
    [
      (302, 529),
      (283, 535),
      (299, 575),
      (309, 620),
      (314, 652),
      (328, 622),
      (323, 575),
      (314, 542),
    ],
  ],
  Muscle.forearms: [
    [
      (336, 630),
      (318, 648),
      (305, 682),
      (285, 692),
      (251, 682),
      (259, 728),
      (280, 778),
      (310, 825),
      (342, 878),
      (360, 908),
      (402, 898),
      (432, 888),
      (410, 830),
      (399, 760),
      (380, 700),
      (360, 662),
    ],
  ],
  Muscle.abs: [
    [(6, 554), (48, 555), (90, 580), (94, 600), (70, 610), (42, 598), (6, 595)],
    [(6, 604), (45, 606), (89, 621), (94, 654), (84, 671), (48, 672), (6, 674)],
    [(6, 682), (50, 680), (91, 686), (88, 725), (70, 741), (6, 744)],
    [(6, 761), (45, 751), (84, 752), (74, 805), (55, 860), (28, 905), (6, 922)],
  ],
  Muscle.obliques: [
    [
      (196, 542),
      (140, 564),
      (101, 582),
      (96, 680),
      (88, 750),
      (75, 805),
      (68, 840),
      (105, 825),
      (142, 805),
      (160, 770),
      (159, 680),
      (178, 630),
      (196, 580),
    ],
  ],
  Muscle.quads: [
    [
      (163, 930),
      (193, 977),
      (211, 1050),
      (215, 1130),
      (209, 1197),
      (190, 1250),
      (170, 1273),
      (153, 1240),
      (155, 1193),
      (175, 1130),
      (179, 1063),
      (170, 997),
      (151, 938),
    ],
    [
      (135, 933),
      (111, 967),
      (98, 1030),
      (95, 1103),
      (117, 1170),
      (139, 1220),
      (158, 1163),
      (178, 1077),
      (175, 1010),
      (155, 957),
    ],
    [
      (95, 1127),
      (65, 1170),
      (55, 1237),
      (65, 1290),
      (90, 1322),
      (117, 1309),
      (135, 1263),
      (135, 1217),
      (115, 1170),
    ],
  ],
  Muscle.calves: [
    [(87, 1400), (73, 1450), (71, 1517), (93, 1557), (105, 1513), (109, 1450)],
    [
      (199, 1400),
      (210, 1450),
      (210, 1497),
      (201, 1533),
      (191, 1463),
      (187, 1420),
    ],
  ],
};

const _back = <Muscle, List<_Shape>>{
  Muscle.upperBack: [
    [
      (4, 284),
      (58, 286),
      (98, 296),
      (148, 316),
      (182, 346),
      (148, 374),
      (105, 379),
      (99, 392),
      (95, 440),
      (89, 470),
      (70, 510),
      (49, 552),
      (30, 580),
      (11, 608),
      (4, 618),
    ],
    [
      (132, 402),
      (102, 432),
      (101, 480),
      (82, 515),
      (110, 529),
      (149, 490),
      (178, 458),
      (169, 432),
    ],
    [(198, 468), (150, 491), (118, 529), (141, 540), (182, 529), (199, 500)],
  ],
  Muscle.rearDelts: [
    [
      (208, 354),
      (178, 361),
      (138, 395),
      (160, 424),
      (200, 454),
      (249, 475),
      (288, 485),
      (280, 445),
      (249, 380),
    ],
  ],
  Muscle.sideDelts: [
    [
      (235, 356),
      (280, 395),
      (297, 440),
      (302, 480),
      (300, 510),
      (291, 485),
      (279, 440),
      (255, 390),
      (224, 361),
    ],
  ],
  Muscle.lats: [
    [
      (199, 542),
      (150, 550),
      (105, 540),
      (72, 526),
      (58, 552),
      (35, 590),
      (24, 630),
      (42, 672),
      (78, 714),
      (101, 708),
      (140, 680),
      (169, 650),
      (184, 620),
      (196, 580),
    ],
  ],
  Muscle.triceps: [
    [
      (218, 473),
      (250, 482),
      (280, 496),
      (299, 516),
      (319, 550),
      (327, 590),
      (331, 630),
      (320, 669),
      (296, 694),
      (280, 679),
      (255, 645),
      (225, 619),
      (206, 590),
      (200, 540),
      (208, 500),
    ],
  ],
  Muscle.forearms: [
    [
      (345, 678),
      (315, 702),
      (285, 711),
      (260, 708),
      (266, 755),
      (290, 795),
      (320, 840),
      (352, 888),
      (369, 929),
      (424, 905),
      (410, 840),
      (399, 765),
      (380, 702),
      (360, 678),
    ],
  ],
  Muscle.lowerBack: [
    [
      (4, 630),
      (30, 645),
      (44, 675),
      (78, 719),
      (89, 750),
      (79, 775),
      (49, 810),
      (4, 862),
    ],
  ],
  Muscle.obliques: [
    [
      (154, 696),
      (130, 701),
      (101, 725),
      (91, 754),
      (82, 776),
      (115, 781),
      (154, 786),
      (161, 758),
    ],
  ],
  Muscle.glutes: [
    [
      (155, 811),
      (110, 799),
      (63, 821),
      (25, 863),
      (3, 898),
      (3, 963),
      (23, 1009),
      (77, 1025),
      (149, 1027),
      (168, 1010),
      (166, 950),
      (175, 897),
      (173, 850),
    ],
  ],
  Muscle.hamstrings: [
    [
      (95, 1043),
      (50, 1033),
      (47, 1103),
      (42, 1163),
      (51, 1230),
      (70, 1302),
      (97, 1315),
      (117, 1250),
      (122, 1190),
      (109, 1103),
    ],
    [
      (150, 1058),
      (105, 1045),
      (107, 1103),
      (120, 1197),
      (142, 1257),
      (158, 1309),
      (185, 1329),
      (186, 1237),
      (177, 1157),
      (170, 1093),
    ],
  ],
  Muscle.calves: [
    [
      (163, 1318),
      (142, 1331),
      (134, 1353),
      (137, 1430),
      (141, 1530),
      (157, 1555),
      (185, 1549),
      (211, 1523),
      (219, 1463),
      (210, 1417),
      (187, 1363),
    ],
    [
      (127, 1347),
      (110, 1325),
      (97, 1333),
      (86, 1397),
      (73, 1463),
      (73, 1523),
      (93, 1575),
      (110, 1578),
      (129, 1543),
      (139, 1497),
      (135, 1430),
    ],
  ],
};
