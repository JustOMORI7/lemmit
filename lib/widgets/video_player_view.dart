import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'package:video_player/video_player.dart';

import '../core/theme/app_colors.dart';

/// Minimal, dependency-light video player: poster while loading, tap to
/// play/pause, seek bar with times, mute, and a fullscreen page. The caller
/// owns autoplay policy (Settings) and NSFW/data-saver gating.
class VideoPlayerView extends StatefulWidget {
  const VideoPlayerView({
    super.key,
    required this.url,
    this.posterUrl,
    this.autoplay = false,
    this.startAt,
  });

  final String url;
  final String? posterUrl;
  final bool autoplay;
  final Duration? startAt;

  @override
  State<VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends State<VideoPlayerView>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _showControls = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      controller.addListener(_onTick);
      if (widget.startAt != null && widget.startAt! > Duration.zero) {
        await controller.seekTo(widget.startAt!);
      }
      if (widget.autoplay) {
        await controller.play();
      }
      setState(() {});
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _onTick() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _controller?.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hideTimer?.cancel();
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    super.dispose();
  }

  void _scheduleHideControls() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && (_controller?.value.isPlaying ?? false)) {
        setState(() => _showControls = false);
      }
    });
  }

  void _togglePlay() {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    setState(() {
      _showControls = true;
      if (c.value.isPlaying) {
        c.pause();
      } else {
        c.play();
        _scheduleHideControls();
      }
    });
  }

  Future<void> _openFullscreen() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final wasPlaying = c.value.isPlaying;
    final position = c.value.position;
    await c.pause();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _VideoFullscreenPage(
          url: widget.url,
          startAt: position,
          autoplay: wasPlaying,
        ),
      ),
    );
  }

  String _format(Duration d) {
    final minutes = d.inMinutes;
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final c = _controller;
    final initialized = c != null && c.value.isInitialized;
    final aspect =
        initialized && c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9;

    return AspectRatio(
      aspectRatio: aspect.clamp(0.5, 2.5).toDouble(),
      child: Stack(
        children: [
          Positioned.fill(
            child: _failed
                ? _VideoError(colors: colors)
                : initialized
                    ? VideoPlayer(c)
                    : _poster(colors),
          ),
          if (!initialized && !_failed)
            const Center(
              child: SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          if (initialized)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() => _showControls = true);
                  _togglePlay();
                },
              ),
            ),
          if (initialized && !c.value.isPlaying)
            Center(
              child: IgnorePointer(
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
          if (initialized && _showControls) _controls(c, colors),
        ],
      ),
    );
  }

  Widget _poster(RemmyColors colors) {
    final poster = widget.posterUrl;
    if (poster == null || poster.isEmpty) {
      return ColoredBox(
        color: colors.surfaceRaised,
        child: Center(
          child: Icon(
            Icons.videocam_outlined,
            size: 36,
            color: colors.textMuted,
          ),
        ),
      );
    }
    return CachedNetworkImage(
      imageUrl: poster,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      filterQuality: FilterQuality.high,
      placeholder: (context, url) => ColoredBox(color: colors.surfaceRaised),
      errorWidget: (context, url, error) => ColoredBox(
        color: colors.surfaceRaised,
        child: Center(
          child: Icon(
            Icons.videocam_outlined,
            size: 36,
            color: colors.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _controls(VideoPlayerController c, RemmyColors colors) {
    final l = AppLocalizations.of(context);
    final value = c.value;
    final duration = value.duration;
    final position = value.position;
    final maxSeconds = duration.inSeconds > 0 ? duration.inSeconds : 1;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 18, 6, 4),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withValues(alpha: 0.65),
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Slider(
              value: position.inSeconds.clamp(0, maxSeconds).toDouble(),
              max: maxSeconds.toDouble(),
              onChanged: (seconds) {
                c.seekTo(Duration(seconds: seconds.round()));
              },
            ),
            Row(
              children: [
                IconButton(
                  tooltip: value.isPlaying ? l.pauseAction : l.playAction,
                  icon: Icon(
                    value.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                  ),
                  onPressed: _togglePlay,
                ),
                Text(
                  '${_format(position)} / ${_format(duration)}',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
                Spacer(),
                IconButton(
                  tooltip: value.volume == 0 ? l.unmuteAction : l.muteAction,
                  icon: Icon(
                    value.volume == 0
                        ? Icons.volume_off_rounded
                        : Icons.volume_up_rounded,
                    color: Colors.white,
                  ),
                  onPressed: () {
                    c.setVolume(value.volume == 0 ? 1 : 0);
                  },
                ),
                IconButton(
                  tooltip: l.fullscreenAction,
                  icon: const Icon(
                    Icons.fullscreen_rounded,
                    color: Colors.white,
                  ),
                  onPressed: _openFullscreen,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoError extends StatelessWidget {
  const _VideoError({required this.colors});

  final RemmyColors colors;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ColoredBox(
      color: colors.surfaceRaised,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 30,
              color: colors.textMuted,
            ),
            SizedBox(height: 8),
            Text(
              l.videoUnavailable,
              style: TextStyle(color: colors.textSecondary, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoFullscreenPage extends StatefulWidget {
  const _VideoFullscreenPage({
    required this.url,
    required this.startAt,
    required this.autoplay,
  });

  final String url;
  final Duration startAt;
  final bool autoplay;

  @override
  State<_VideoFullscreenPage> createState() => _VideoFullscreenPageState();
}

class _VideoFullscreenPageState extends State<_VideoFullscreenPage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: VideoPlayerView(
          url: widget.url,
          autoplay: widget.autoplay,
          startAt: widget.startAt,
        ),
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => Navigator.of(context).pop(),
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        child: const Icon(Icons.close_rounded),
      ),
    );
  }
}
