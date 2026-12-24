// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'dart:async';
import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:http/http.dart' as http;
import 'package:opennutritracker/physiqueos/core/backup/backup_contributor.dart';
import 'package:opennutritracker/physiqueos/core/store/json_records.dart';
import 'package:opennutritracker/physiqueos/core/store/physique_store.dart';
import 'package:opennutritracker/physiqueos/features/music/domain/youtube_video.dart';

/// YouTube has no such video, or shows it to nobody else.
class YouTubeNotFound implements Exception {
  const YouTubeNotFound();
}

typedef _Saved = ({YouTubeVideo video, DateTime at});

/// The YouTube videos and playlists the user keeps for the gym. Only links and
/// names are stored: the videos stay on YouTube.
class YouTubeLibrary {
  final JsonRecords<_Saved> _records;
  final http.Client _client;

  YouTubeLibrary(PhysiqueStore store, {http.Client? client})
    : _client = client ?? http.Client(),
      _records = JsonRecords(
        store,
        prefix: 'youtube',
        fromJson: (id, json) => (
          video: YouTubeVideo.fromJson(id, json),
          at: DateTime.parse(json['at'] as String),
        ),
        toJson: (saved) => {
          if (saved.video.isList) 'list': true,
          'title': ?saved.video.title,
          'author': ?saved.video.author,
          'at': saved.at.toIso8601String(),
        },
      );

  BackupContributor get backup =>
      RecordsBackupContributor('physiqueos/youtube.json', [_records]);

  /// In the order they were added.
  Future<List<YouTubeVideo>> getAll() async => [
    for (final saved in (await _records.getAll()).values.sortedBy(
      (saved) => saved.at,
    ))
      saved.video,
  ];

  /// Keeps [video] under the name YouTube gives it.
  Future<YouTubeVideo> add(YouTubeVideo video) async {
    final named = await _named(video);
    await _records.put(named.id, (video: named, at: DateTime.now())).orThrow;
    return named;
  }

  Future<void> remove(YouTubeVideo video) => _records.delete(video.id).orThrow;

  /// Asks YouTube, over the address it has for this (https://oembed.com).
  Future<YouTubeVideo> _named(YouTubeVideo video) async {
    final http.Response answer;
    try {
      answer = await _client
          .get(
            Uri.https('www.youtube.com', 'oembed', {
              'url': '${video.link}',
              'format': 'json',
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on Exception {
      // Without a network it is kept without a name.
      return video;
    }
    if (const {400, 404}.contains(answer.statusCode)) {
      throw const YouTubeNotFound();
    }
    try {
      final json =
          jsonDecode(utf8.decode(answer.bodyBytes)) as Map<String, dynamic>;
      return YouTubeVideo(
        video.id,
        isList: video.isList,
        title: json['title'] as String?,
        author: json['author_name'] as String?,
      );
    } on Object {
      return video;
    }
  }
}
