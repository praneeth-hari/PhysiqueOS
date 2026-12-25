// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:flutter/services.dart';
import 'package:logging/logging.dart';
import 'package:opennutritracker/physiqueos/features/music/data/youtube_library.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_station.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_video.dart';
import 'package:physiqueos_l10n/physiqueos_l10n.dart';

/// Keeps the links the user shares from YouTube to PhysiqueOS, and says so in
/// Android's own message, whatever the app shows.
class YouTubeShare {
  static final _log = Logger('YouTubeShare');
  static const _channel = MethodChannel('physiqueos/youtube-share');

  final YouTubeStation _station;
  final PhysiqueStrings Function() _l10n;

  const YouTubeShare(this._station, this._l10n);

  Future<void> start() async {
    _channel.setMethodCallHandler((_) => _take());
    await _take();
  }

  Future<void> _take() async {
    try {
      final text = await _channel.invokeMethod<String>('take');
      if (text == null) return;
      final l10n = _l10n();
      await _channel.invokeMethod('tell', await _keep(text, l10n));
    } on Object catch (e, stack) {
      _log.warning('Could not take what was shared', e, stack);
    }
  }

  Future<String> _keep(String text, PhysiqueStrings l10n) async {
    final video = YouTubeVideo.parse(text);
    if (video == null) return l10n.youtubeNoLink;
    try {
      final added = await _station.add(video);
      return l10n.youtubeAdded(added.title ?? l10n.youtubeVideo);
    } on YouTubeNotFound {
      return l10n.youtubeNotFound;
    } on Object catch (e, stack) {
      _log.warning('Could not keep a video', e, stack);
      return l10n.physiqueSaveError;
    }
  }
}
