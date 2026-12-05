import 'package:flutter_test/flutter_test.dart';
import 'package:aji_tfarraj/features/shows/domain/show.dart';
import 'package:aji_tfarraj/features/videos/domain/video_item.dart';

Map<String, dynamic> _show([Map<String, dynamic> extra = const {}]) => {
      'id': 7,
      'title': 'Jam Show',
      'is_active': true,
      ...extra,
    };

void main() {
  group('videos on a show', () {
    test('keep the admin\'s order, their kind and the platform', () {
      final show = Show.fromJson(_show({
        'videos': [
          {'type': 'file', 'url': 'https://api.test/media/shows/videos/a.mp4'},
          {
            'type': 'link',
            'url': 'https://youtu.be/dQw4w9WgXcQ',
            'platform': 'youtube',
            'thumbnail_url': 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
          },
        ],
      }));

      expect(show.videos.map((v) => v.kind),
          [VideoItemKind.file, VideoItemKind.link]);
      expect(show.videos.last.platform, 'youtube');
      expect(show.videos.last.thumbnailUrl, isNotNull);
    });

    test('an older server without the key means no videos, not a crash', () {
      expect(Show.fromJson(_show()).videos, isEmpty);
      expect(Show.fromJson(_show({'videos': null})).videos, isEmpty);
    });

    test('unreadable items are dropped', () {
      final show = Show.fromJson(_show({
        'videos': [
          {'type': 'hologram', 'url': 'https://a.ma/x'},
          {'type': 'link', 'url': 'javascript:alert(1)'},
          'nonsense',
          {'type': 'link', 'url': 'https://www.tiktok.com/@2m/video/1'},
        ],
      }));

      expect(show.videos, hasLength(1));
      expect(show.videos.single.url, 'https://www.tiktok.com/@2m/video/1');
    });

    test('survive a round trip through toJson', () {
      final show = Show.fromJson(_show({
        'videos': [
          {
            'type': 'link',
            'url': 'https://instagram.com/reel/x',
            'platform': 'instagram'
          },
        ],
      }));

      final again = Show.fromJson(show.toJson());
      expect(again.videos.single.platform, 'instagram');
      expect(again.videos.single.kind, VideoItemKind.link);
    });
  });
}
