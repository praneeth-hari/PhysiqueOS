// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_video.dart';

/// Android's view of a YouTube page, from `PhysiqueYouTubePlayer.kt`.
const _viewType = 'physiqueos/youtube-view';

MethodChannel _channelOf(int id) => MethodChannel('$_viewType/$id');

/// YouTube's embedded player, which [station] controls.
class YouTubeSurface extends StatefulWidget {
  final YouTubeStation station;

  const YouTubeSurface(this.station, {super.key});

  @override
  State<YouTubeSurface> createState() => _YouTubeSurfaceState();
}

class _YouTubeSurfaceState extends State<YouTubeSurface>
    implements YouTubeControls {
  MethodChannel? _channel;

  /// Changed to start over with a new page.
  int _attempt = 0;
  bool _isShown = true;

  // Off for a page that another one covers. YouTube's player may not go on
  // unseen.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isShown = TickerMode.valuesOf(context).enabled;
    if (_isShown && !isShown) widget.station.pause();
    _isShown = isShown;
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    widget.station.detach(this);
    super.dispose();
  }

  void _created(int id) {
    _channel = _channelOf(id)..setMethodCallHandler(_heard);
  }

  Future<void> _heard(MethodCall call) async {
    if (!mounted) return;
    final station = widget.station;
    switch (call.method) {
      case 'ready':
        station.attach(this);
      case 'state':
        station.onState(call.arguments as int);
      case 'problem':
        station.onProblem(call.arguments as int);
      case 'gone':
        station
          ..detach(this)
          ..onProblem(-1);
        setState(() => _attempt++);
    }
  }

  @override
  Widget build(BuildContext context) => AndroidView(
    key: ValueKey(_attempt),
    viewType: _viewType,
    onPlatformViewCreated: _created,
  );

  Future<void> _call(String method, [Object? arguments]) async =>
      _channel?.invokeMethod<void>(method, arguments);

  @override
  Future<void> load(YouTubeVideo video, {required bool play}) =>
      _call('load', {'id': video.id, 'isList': video.isList, 'play': play});

  @override
  Future<void> play() => _call('play');

  @override
  Future<void> pause() => _call('pause');

  @override
  Future<void> next() => _call('next');

  @override
  Future<void> previous() => _call('previous');
}

/// YouTube's own site, at what it finds for [search].
class YouTubeSite extends StatefulWidget {
  final String search;

  /// The address of the page, each time it changes.
  final ValueChanged<String> onAddress;

  const YouTubeSite({super.key, required this.search, required this.onAddress});

  @override
  State<YouTubeSite> createState() => YouTubeSiteState();
}

class YouTubeSiteState extends State<YouTubeSite> {
  MethodChannel? _channel;

  /// False when there is no page to go back to.
  Future<bool> goBack() async =>
      await _channel?.invokeMethod<bool>('back') ?? false;

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AndroidView(
    viewType: _viewType,
    creationParams: {'search': widget.search},
    creationParamsCodec: const StandardMessageCodec(),
    gestureRecognizers: {
      Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
    },
    onPlatformViewCreated: (id) {
      _channel = _channelOf(id)
        ..setMethodCallHandler((call) async {
          if (mounted && call.method == 'address') {
            widget.onAddress(call.arguments as String? ?? '');
          }
        });
    },
  );
}
