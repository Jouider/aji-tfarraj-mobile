/// Where a video comes from.
enum VideoItemKind {
  /// Uploaded by the team: played inside the app.
  file,

  /// A reel that lives on Instagram, TikTok, YouTube…: opened there.
  link,
}

/// One video or reel an admin attached to a show or a casting call.
///
/// The server sends the same shape for both (`App\Support\VideoItems`), in
/// the admin's order.
class VideoItem {
  final VideoItemKind kind;
  final String url;

  /// `instagram`, `tiktok`, `youtube`, `facebook` or `web`, for links.
  final String? platform;

  /// A still the platform gives away (YouTube only).
  final String? thumbnailUrl;

  const VideoItem({
    required this.kind,
    required this.url,
    this.platform,
    this.thumbnailUrl,
  });

  bool get isFile => kind == VideoItemKind.file;

  /// A kind this build does not know, or anything that is not a web address,
  /// is dropped: a tile that opens nothing is worse than no tile.
  static VideoItem? fromJson(Map<String, dynamic> json) {
    final kind = switch (json['type']) {
      'file' => VideoItemKind.file,
      'link' => VideoItemKind.link,
      _ => null,
    };
    final url = json['url'];
    if (kind == null || url is! String || !isWebUrl(url)) return null;

    return VideoItem(
      kind: kind,
      url: url,
      platform: json['platform'] as String?,
      thumbnailUrl: json['thumbnail_url'] is String &&
              isWebUrl(json['thumbnail_url'] as String)
          ? json['thumbnail_url'] as String
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'type': kind.name,
        'url': url,
        'platform': platform,
        'thumbnail_url': thumbnailUrl,
      };
}

/// The `videos` list of a payload, unreadable items left out. Anything that
/// is not a list (an older server, a missing key) reads as no videos.
List<VideoItem> videoItemsFromJson(Object? raw) => raw is List
    ? raw
        .whereType<Map<String, dynamic>>()
        .map(VideoItem.fromJson)
        .whereType<VideoItem>()
        .toList(growable: false)
    : const [];

/// http(s) with a host — nothing else is opened from the app.
bool isWebUrl(String? value) {
  final uri = Uri.tryParse(value?.trim() ?? '');
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty;
}
