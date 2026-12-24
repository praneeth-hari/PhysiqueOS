// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// A video or a playlist of YouTube, by YouTube's id for it.
class YouTubeVideo {
  static final _id = RegExp(r'^[A-Za-z0-9_-]{5,64}$');
  static final _link = RegExp(r'https?://\S+');

  final String id;
  final bool isList;
  final String? title;
  final String? author;

  const YouTubeVideo(this.id, {this.isList = false, this.title, this.author});

  /// The one that [text] links to, which may say more around the link. Null
  /// when there is none.
  static YouTubeVideo? parse(String text) {
    for (final match in _link.allMatches(text)) {
      final uri = Uri.tryParse(match[0]!);
      if (uri == null) continue;
      final host = uri.host.toLowerCase();
      final path = uri.pathSegments;
      final id = switch (path) {
        [final id, ...] when host == 'youtu.be' => id,
        _ when host != 'youtube.com' && !host.endsWith('.youtube.com') => null,
        ['watch', ...] => uri.queryParameters['v'],
        ['shorts' || 'live' || 'embed', final id, ...] => id,
        _ => null,
      };
      if (id != null && _id.hasMatch(id)) return YouTubeVideo(id);
      final list = uri.queryParameters['list'];
      if (host.endsWith('youtube.com') &&
          path.firstOrNull == 'playlist' &&
          list != null &&
          _id.hasMatch(list)) {
        return YouTubeVideo(list, isList: true);
      }
    }
    return null;
  }

  Uri get link => isList
      ? Uri.https('www.youtube.com', 'playlist', {'list': id})
      : Uri.https('www.youtube.com', 'watch', {'v': id});

  factory YouTubeVideo.fromJson(String id, Map<String, dynamic> json) {
    if (!_id.hasMatch(id)) throw FormatException('Not an id', id);
    return YouTubeVideo(
      id,
      isList: json['list'] == true,
      title: json['title'] as String?,
      author: json['author'] as String?,
    );
  }
}
