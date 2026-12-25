// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/core/styles/dimens.dart';
import 'package:opennutritracker/generated/l10n.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Moves, zooms and turns a photo under a window: a round one, or one with the
/// photo's own shape.
class AdjustPictureScreen extends StatefulWidget {
  /// Belongs to this page, which disposes of it.
  final ui.Image _photo;
  final bool _isRound;

  const AdjustPictureScreen._(this._photo, this._isRound);

  /// What is in the window in the end, as a PNG. Null when the user cancels.
  /// Fails when there is no photo at [path].
  static Future<Uint8List?> open(
    BuildContext context,
    String path, {
    bool isRound = true,
  }) async {
    final navigator = Navigator.of(context);
    final photo = await _read(path);
    if (!navigator.mounted) {
      photo.dispose();
      return null;
    }
    return navigator.push(
      MaterialPageRoute<Uint8List>(
        fullscreenDialog: true,
        builder: (_) => AdjustPictureScreen._(photo, isRound),
      ),
    );
  }

  /// More than is ever kept, and a photo of a new phone fits in the memory.
  static const _longestShortSide = 1600;

  static Future<ui.Image> _read(String path) async {
    final codec = await ui.instantiateImageCodecWithSize(
      await ui.ImmutableBuffer.fromFilePath(path),
      getTargetSize: (width, height) {
        final scale = _longestShortSide / math.min(width, height);
        return scale >= 1
            ? const ui.TargetImageSize()
            : ui.TargetImageSize(
                width: (width * scale).round(),
                height: (height * scale).round(),
              );
      },
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  State<AdjustPictureScreen> createState() => _AdjustPictureScreenState();
}

class _AdjustPictureScreenState extends State<AdjustPictureScreen> {
  static final _log = Logger('AdjustPictureScreen');

  static const _maxZoom = 5.0;

  /// As large as a picture is kept (`UserImageStorage`).
  static const _mostPixels = 1024;

  late ui.Image _photo = widget._photo;

  /// How often the photo's short side is as long as the window's.
  double _zoom = 1;

  /// The point of the photo in the middle of the window, in short sides.
  late Offset _at = _middle;

  /// The zoom, and the point under the fingers, as they came down.
  late (double, Offset) _held;

  bool _busy = false;

  @override
  void dispose() {
    _photo.dispose();
    super.dispose();
  }

  int get _shortSide => math.min(_photo.width, _photo.height);

  Size get _size =>
      Size(_photo.width.toDouble(), _photo.height.toDouble()) /
      _shortSide.toDouble();

  Offset get _middle => _size.center(Offset.zero);

  /// The window, in short sides of the photo that is not zoomed.
  Size get _window => widget._isRound ? const Size.square(1) : _size;

  /// Puts [at] in the middle of the window, as far as the photo still fills it.
  void _show(Offset at, double zoom) {
    final edge = _window / (2 * zoom);
    double within(double at, double edge, double size) =>
        at.clamp(edge, math.max(edge, size - edge));
    setState(() {
      _zoom = zoom;
      _at = Offset(
        within(at.dx, edge.width, _size.width),
        within(at.dy, edge.height, _size.height),
      );
    });
  }

  Future<void> _inTurn(Future<void> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final failed = physiqueStringsOf(context).photosPickFailed;
    try {
      await work();
    } on Object catch (e) {
      _log.warning('Could not draw the picture: ${e.runtimeType}');
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static Future<ui.Image> _drawn(
    void Function(Canvas canvas) draw, {
    required int width,
    required int height,
  }) async {
    final recorder = ui.PictureRecorder();
    draw(Canvas(recorder));
    final drawing = recorder.endRecording();
    try {
      return await drawing.toImage(width, height);
    } finally {
      drawing.dispose();
    }
  }

  /// A quarter to the right.
  Future<void> _turn() => _inTurn(() async {
    final before = _photo;
    final turned = await _drawn(
      (canvas) => canvas
        ..translate(before.height.toDouble(), 0)
        ..rotate(math.pi / 2)
        ..drawImage(before, Offset.zero, Paint()),
      width: before.height,
      height: before.width,
    );
    if (!mounted) return turned.dispose();
    _photo = turned;
    before.dispose();
    _show(_middle, 1);
  });

  Future<void> _save() => _inTurn(() async {
    final from = Rect.fromCenter(
      center: _at * _shortSide.toDouble(),
      width: _window.width * _shortSide / _zoom,
      height: _window.height * _shortSide / _zoom,
    );
    final scale = widget._isRound
        ? math.min(1.0, _mostPixels / from.shortestSide)
        : 1.0;
    final size = from.size * scale;
    final (width, height) = (
      math.max(1, size.width.round()),
      math.max(1, size.height.round()),
    );
    final cut = await _drawn(
      (canvas) => canvas.drawImageRect(
        _photo,
        from,
        Offset.zero & Size(width.toDouble(), height.toDouble()),
        Paint()..filterQuality = FilterQuality.medium,
      ),
      width: width,
      height: height,
    );
    try {
      final data = await cut.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Could not encode the picture');
      if (mounted) Navigator.pop(context, data.buffer.asUint8List());
    } finally {
      cut.dispose();
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = physiqueStringsOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: Semantics(
          identifier: 'adjust-cancel',
          child: const CloseButton(),
        ),
        title: Text(l10n.pictureAdjust),
        actions: [
          Semantics(
            identifier: 'adjust-save',
            child: TextButton(
              onPressed: _busy ? null : _save,
              child: Text(S.of(context).buttonSaveLabel),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: LayoutBuilder(builder: _stage)),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Dimens.spacing16,
                Dimens.spacing12,
                Dimens.spacing16,
                0,
              ),
              child: Text(
                widget._isRound ? l10n.pictureAdjustHelp : l10n.photoAdjustHelp,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(Dimens.spacing16),
              child: Row(
                children: [
                  const Icon(Icons.image_outlined, size: 16),
                  Expanded(child: _slider(l10n)),
                  const Icon(Icons.image_outlined, size: 26),
                  const SizedBox(width: Dimens.spacing8),
                  Semantics(
                    identifier: 'adjust-turn',
                    child: IconButton(
                      tooltip: l10n.pictureTurn,
                      icon: const Icon(Icons.rotate_90_degrees_cw_rounded),
                      onPressed: _busy ? null : _turn,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The photo under its window. Fingers move it from anywhere around it.
  Widget _stage(BuildContext context, BoxConstraints room) {
    final inside = applyBoxFit(
      BoxFit.contain,
      _window,
      Size(
        math.max(1, room.maxWidth - 2 * Dimens.spacing16),
        math.max(1, room.maxHeight - 2 * Dimens.spacing16),
      ),
    ).destination;

    /// A short side of the photo that is not zoomed.
    final window = inside.shortestSide;

    /// From the middle to where the fingers are, in short sides.
    Offset fingers(Offset at, double zoom) =>
        (at - room.biggest.center(Offset.zero)) / (window * zoom);

    return Semantics(
      identifier: 'adjust-window',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (touch) =>
            _held = (_zoom, _at + fingers(touch.localFocalPoint, _zoom)),
        onScaleUpdate: (touch) {
          if (_busy) return;
          final (zoomBefore, held) = _held;
          final zoom = (zoomBefore * touch.scale).clamp(1.0, _maxZoom);
          _show(held - fingers(touch.localFocalPoint, zoom), zoom);
        },
        child: ClipRect(
          child: CustomPaint(
            size: room.biggest,
            painter: _Stage(
              _photo,
              at: _at * _shortSide.toDouble(),
              scale: window * _zoom / _shortSide,
              window: inside,
              isRound: widget._isRound,
            ),
          ),
        ),
      ),
    );
  }

  Widget _slider(PhysiqueStrings l10n) => Semantics(
    identifier: 'adjust-zoom',
    label: l10n.pictureZoom,
    child: Slider(
      min: 1,
      max: _maxZoom,
      value: _zoom,
      semanticFormatterCallback: (zoom) => '${(zoom * 100).round()}%',
      onChanged: _busy ? null : (zoom) => _show(_at, zoom),
    ),
  );
}

/// The photo, darker outside of the window in the middle.
class _Stage extends CustomPainter {
  final ui.Image photo;

  /// The pixel of the photo in the middle.
  final Offset at;
  final double scale;
  final Size window;
  final bool isRound;

  const _Stage(
    this.photo, {
    required this.at,
    required this.scale,
    required this.window,
    required this.isRound,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final frame = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: middle,
        width: window.width,
        height: window.height,
      ),
      Radius.circular(isRound ? window.shortestSide / 2 : 0),
    );
    canvas
      ..drawImageRect(
        photo,
        Offset.zero & Size(photo.width.toDouble(), photo.height.toDouble()),
        (middle - at * scale) & Size(photo.width * scale, photo.height * scale),
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(frame),
        Paint()..color = const Color(0xB3000000),
      )
      ..drawRRect(
        frame.deflate(0.75),
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_Stage old) =>
      photo != old.photo ||
      at != old.at ||
      scale != old.scale ||
      window != old.window;
}
