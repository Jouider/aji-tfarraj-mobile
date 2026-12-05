import 'dart:ui' show ImageFilter;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'package:aji_tfarraj/app/design_system/spacing.dart';
import 'package:aji_tfarraj/app/design_system/typography.dart';

/// Uploaded videos (a show's, a casting call's), full screen, one after the
/// other — swipe up for the next, like the reels people already know.
///
/// Only the video on screen is loaded: on a Moroccan mobile plan, buffering
/// the next three "just in case" is someone's data gone.
class ReelsScreen extends StatefulWidget {
  const ReelsScreen({
    super.key,
    required this.urls,
    required this.errorText,
    required this.retryText,
    this.initialIndex = 0,
    this.posterUrl,
  });

  final List<String> urls;
  final int initialIndex;

  /// The show's or the call's cover, blurred behind a video while it loads.
  final String? posterUrl;
  final String errorText;
  final String retryText;

  static Future<void> open(
    BuildContext context, {
    required List<String> urls,
    required String errorText,
    required String retryText,
    int initialIndex = 0,
    String? posterUrl,
  }) {
    // Root navigator: above any floating bar, the whole screen for the video.
    return Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
      opaque: true,
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, __, ___) => ReelsScreen(
        urls: urls,
        initialIndex: initialIndex,
        posterUrl: posterUrl,
        errorText: errorText,
        retryText: retryText,
      ),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
    ));
  }

  @override
  State<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends State<ReelsScreen> {
  late final PageController _pages =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _muted = false;

  @override
  void initState() {
    super.initState();
    // Nobody watching a reel wants the screen to dim halfway through.
    WakelockPlus.enable().catchError((_) {});
  }

  @override
  void dispose() {
    WakelockPlus.disable().catchError((_) {});
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.urls.length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              itemCount: count,
              onPageChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _index = i);
              },
              itemBuilder: (_, i) => _ReelPage(
                key: ValueKey('reel-$i-${widget.urls[i]}'),
                url: widget.urls[i],
                active: i == _index,
                muted: _muted,
                posterUrl: widget.posterUrl,
                errorText: widget.errorText,
                retryText: widget.retryText,
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    _RoundButton(
                      icon: Icons.close_rounded,
                      tooltip:
                          MaterialLocalizations.of(context).closeButtonTooltip,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (count > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${_index + 1}/$count',
                          style: AppTypography.caption.copyWith(
                              color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    const Spacer(),
                    _RoundButton(
                      icon: _muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      onTap: () => setState(() => _muted = !_muted),
                    ),
                  ],
                ),
              ),
            ),
            if (count > 1 && _index < count - 1)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 56,
                child: IgnorePointer(child: _SwipeHint()),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReelPage extends StatefulWidget {
  const _ReelPage({
    super.key,
    required this.url,
    required this.active,
    required this.muted,
    required this.errorText,
    required this.retryText,
    this.posterUrl,
  });

  final String url;
  final bool active;
  final bool muted;
  final String? posterUrl;
  final String errorText;
  final String retryText;

  @override
  State<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends State<_ReelPage> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;

  /// Paused by a tap — then coming back to the app does not restart it.
  bool _userPaused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.active) _start();
  }

  @override
  void didUpdateWidget(_ReelPage old) {
    super.didUpdateWidget(old);
    if (widget.active != old.active) {
      widget.active ? _start() : _stop();
    }
    if (widget.muted != old.muted) {
      _controller?.setVolume(widget.muted ? 0 : 1);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      if (widget.active && !_userPaused) controller.play();
    } else {
      controller.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  void _start() {
    final previous = _controller;
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    _failed = false;
    _userPaused = false;
    previous?.dispose();

    controller.setLooping(true);
    controller.initialize().then((_) {
      if (!mounted || _controller != controller) return;
      controller.setVolume(widget.muted ? 0 : 1);
      if (widget.active) controller.play();
      setState(() {});
    }).catchError((Object _) {
      if (!mounted || _controller != controller) return;
      setState(() => _failed = true);
    });
    if (mounted) setState(() {});
  }

  void _stop() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
    if (mounted) setState(() {});
  }

  void _toggle() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (controller.value.isPlaying) {
        controller.pause();
        _userPaused = true;
      } else {
        controller.play();
        _userPaused = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (widget.posterUrl != null && !ready)
            Opacity(
              opacity: 0.35,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: CachedNetworkImage(
                  imageUrl: widget.posterUrl!,
                  fit: BoxFit.cover,
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),
          if (ready)
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            )
          else if (_failed)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.videocam_off_outlined,
                      color: Colors.white70, size: 44),
                  const SizedBox(height: AppSpacing.sm),
                  Text(widget.errorText,
                      style: AppTypography.bodyMedium
                          .copyWith(color: Colors.white70)),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    onPressed: _start,
                    child: Text(widget.retryText,
                        style: const TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            )
          else
            const Center(
              child: SizedBox(
                width: 34,
                height: 34,
                child: CircularProgressIndicator(
                    strokeWidth: 2.5, color: Colors.white),
              ),
            ),
          if (ready)
            Center(
              child: AnimatedOpacity(
                opacity: _userPaused ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow_rounded,
                      color: Colors.white, size: 44),
                ),
              ),
            ),
          if (ready)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: VideoProgressIndicator(
                      controller,
                      allowScrubbing: true,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      colors: VideoProgressColors(
                        playedColor: Colors.white,
                        bufferedColor: Colors.white.withValues(alpha: 0.35),
                        backgroundColor: Colors.white.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap, this.tooltip});

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white),
        onPressed: onTap,
      ),
    );
  }
}

/// A chevron that nudges upward: there is another video below.
class _SwipeHint extends StatefulWidget {
  const _SwipeHint();

  @override
  State<_SwipeHint> createState() => _SwipeHintState();
}

class _SwipeHintState extends State<_SwipeHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -6 * Curves.easeInOut.transform(_controller.value)),
        child: child,
      ),
      child: Icon(Icons.keyboard_arrow_up_rounded,
          color: Colors.white.withValues(alpha: 0.7), size: 32),
    );
  }
}
