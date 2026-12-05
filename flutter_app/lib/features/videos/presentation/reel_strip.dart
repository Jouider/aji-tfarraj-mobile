import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:aji_tfarraj/app/design_system/colors.dart';
import 'package:aji_tfarraj/app/design_system/motion.dart';
import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';
import 'package:aji_tfarraj/features/campaigns/presentation/campaign_actions.dart';
import 'package:aji_tfarraj/features/videos/domain/video_item.dart';
import 'package:aji_tfarraj/features/videos/presentation/reels_screen.dart';

/// The words a reel strip needs, from the screen's own copy.
class ReelLabels {
  const ReelLabels({
    required this.watch,
    required this.open,
    required this.videoError,
    required this.linkError,
    required this.retry,
  });

  /// On an uploaded video's tile ("Regarder").
  final String watch;

  /// On a link to a platform the app has no name for ("Ouvrir").
  final String open;
  final String videoError;
  final String linkError;
  final String retry;
}

/// Plays [video] where it lives: an uploaded one full screen in the app,
/// swiping through the other uploaded ones; a link in Instagram, TikTok,
/// YouTube… or the browser.
Future<void> openVideoItem(
  BuildContext context, {
  required List<VideoItem> videos,
  required VideoItem video,
  required ReelLabels labels,
  String? posterUrl,
}) async {
  if (!video.isFile) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final opened = await openCampaignUrl(video.url);
    if (!opened) {
      messenger?.showSnackBar(SnackBar(content: Text(labels.linkError)));
    }
    return;
  }
  final files = videos.where((v) => v.isFile).map((v) => v.url).toList();
  await ReelsScreen.open(
    context,
    urls: files,
    initialIndex: files.indexOf(video.url).clamp(0, files.length - 1),
    posterUrl: posterUrl,
    errorText: labels.videoError,
    retryText: labels.retry,
  );
}

/// Reels, side by side in the admin's order, full width so the strip scrolls
/// out to the screen's edge. A video uploaded here plays in the app; a link
/// opens where the reel lives.
class ReelStrip extends StatelessWidget {
  const ReelStrip({
    super.key,
    required this.videos,
    required this.labels,
    this.coverUrl,
  });

  final List<VideoItem> videos;
  final ReelLabels labels;

  /// The show's or the call's cover: blurred behind an uploaded video's tile
  /// and behind the video while it loads.
  final String? coverUrl;

  static const height = 216.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        itemCount: videos.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (_, i) => FadeSlideIn(
          index: i,
          child: Pressable(
            onTap: () => openVideoItem(
              context,
              videos: videos,
              video: videos[i],
              labels: labels,
              posterUrl: coverUrl,
            ),
            child: SizedBox(
              width: height * 9 / 16,
              child: _ReelTile(
                video: videos[i],
                coverUrl: coverUrl,
                labels: labels,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReelTile extends StatelessWidget {
  const _ReelTile({
    required this.video,
    required this.coverUrl,
    required this.labels,
  });

  final VideoItem video;
  final String? coverUrl;
  final ReelLabels labels;

  @override
  Widget build(BuildContext context) {
    final platform = PlatformStyle.of(video.platform);
    final still = video.isFile ? coverUrl : video.thumbnailUrl;

    final Widget background;
    if (still != null) {
      final image = CachedNetworkImage(
        imageUrl: still,
        fit: BoxFit.cover,
        errorWidget: (_, __, ___) => DecoratedBox(
          decoration: BoxDecoration(
              gradient:
                  video.isFile ? AppColors.hotGradient : platform.gradient),
        ),
      );
      // The cover is the poster, not a frame of this video: blurred,
      // so it reads as a backdrop rather than a promise of what plays.
      background = video.isFile
          ? ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: image,
            )
          : image;
    } else {
      background = DecoratedBox(
        decoration: BoxDecoration(
          gradient: video.isFile ? AppColors.hotGradient : platform.gradient,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          background,
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0xB3000000)],
              ),
            ),
          ),
          if (!video.isFile)
            PositionedDirectional(
              top: 8,
              start: 8,
              child: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  gradient: platform.gradient,
                  borderRadius: BorderRadius.circular(8),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.4)),
                ),
                child: Icon(platform.icon, size: 14, color: Colors.white),
              ),
            ),
          Center(
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(color: Color(0x66000000), blurRadius: 12),
                ],
              ),
              child: const Icon(Icons.play_arrow_rounded,
                  size: 30, color: Colors.black),
            ),
          ),
          PositionedDirectional(
            start: 10,
            end: 10,
            bottom: 10,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    video.isFile
                        ? labels.watch
                        : (platform.name ?? labels.open),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (!video.isFile)
                  const Icon(Icons.open_in_new_rounded,
                      size: 13, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A reel platform's colours, glyph and name, for a link tile.
class PlatformStyle {
  const PlatformStyle({
    required this.name,
    required this.gradient,
    required this.icon,
  });

  final String? name;
  final Gradient gradient;
  final IconData icon;

  static PlatformStyle of(String? platform) => switch (platform) {
        'instagram' => const PlatformStyle(
            name: 'Instagram',
            icon: Icons.camera_alt_outlined,
            gradient: LinearGradient(
              begin: Alignment.bottomLeft,
              end: Alignment.topRight,
              colors: [
                Color(0xFFFEDA75),
                Color(0xFFFA7E1E),
                Color(0xFFD62976),
                Color(0xFF962FBF),
                Color(0xFF4F5BD5),
              ],
            ),
          ),
        'tiktok' => const PlatformStyle(
            name: 'TikTok',
            icon: Icons.tiktok,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF25F4EE), Color(0xFF111111), Color(0xFFFE2C55)],
              stops: [0, 0.5, 1],
            ),
          ),
        'youtube' => const PlatformStyle(
            name: 'YouTube',
            icon: Icons.play_arrow_rounded,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFF3B3B), Color(0xFFB00000)],
            ),
          ),
        'facebook' => const PlatformStyle(
            name: 'Facebook',
            icon: Icons.facebook,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF3B8BFF), Color(0xFF0D5BD7)],
            ),
          ),
        _ => const PlatformStyle(
            name: null,
            icon: Icons.ondemand_video_rounded,
            gradient: AppColors.actionGradient,
          ),
      };
}
