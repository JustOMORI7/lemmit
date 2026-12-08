import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/settings/app_settings.dart';
import '../core/settings/settings_controller.dart';
import '../core/theme/app_colors.dart';
import '../features/shell/connectivity_controller.dart';
import 'sensitive_reveal.dart';

/// Full-bleed post image with a fixed aspect ratio in feeds.
///
/// Respects the "load images" preference and can blur media behind a
/// tap-to-reveal surface.
class PostMedia extends StatefulWidget {
  const PostMedia({
    super.key,
    required this.imageUrl,
    this.aspectRatio = 16 / 9,
    this.altText,
    this.onTap,
    this.blurred = false,
  });

  final String imageUrl;
  final double aspectRatio;
  final String? altText;
  final VoidCallback? onTap;
  final bool blurred;

  @override
  State<PostMedia> createState() => _PostMediaState();
}

class _PostMediaState extends State<PostMedia> {
  bool _forceLoad = false;

  bool _allowed(BuildContext context) {
    if (_forceLoad) return true;
    final mode = maybeSettings(context)?.feedImageMode ?? FeedImageMode.always;
    if (mode == FeedImageMode.never) return false;
    if (mode == FeedImageMode.wifiOnly) {
      try {
        return context.watch<ConnectivityController>().onWifi;
      } on Object {
        return true;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final colors = context.colors;
    final allowed = _allowed(context);

    final image = allowed
        ? CachedNetworkImage(
            imageUrl: widget.imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            memCacheWidth: (width * dpr).clamp(320, 1800).round(),
            fadeInDuration: const Duration(milliseconds: 180),
            placeholder: (context, url) => ColoredBox(
              color: colors.surfaceRaised,
              child: const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (context, url, error) => _Unavailable(colors: colors),
          )
        : _ImagePaused(
            colors: colors,
            onLoad: () => setState(() => _forceLoad = true),
          );

    Widget content = KeyedSubtree(key: ValueKey(widget.imageUrl), child: image);
    if (widget.blurred) {
      content = SensitiveReveal(
        label: 'Sensitive media',
        borderRadius: 0,
        child: image,
      );
    }

    return Semantics(
      image: true,
      label: widget.altText == null || widget.altText!.isEmpty
          ? 'Post image'
          : widget.altText,
      child: AspectRatio(
        aspectRatio: widget.aspectRatio,
        child: GestureDetector(
          onTap: widget.onTap,
          child: content,
        ),
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.colors});

  final LemmitColors colors;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: colors.surfaceRaised,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              color: colors.textMuted,
              size: 30,
            ),
            const SizedBox(height: 6),
            Text(
              'Image unavailable',
              style: TextStyle(
                color: colors.textMuted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePaused extends StatelessWidget {
  const _ImagePaused({required this.colors, required this.onLoad});

  final LemmitColors colors;
  final VoidCallback onLoad;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: colors.surfaceRaised,
      child: Center(
        child: InkWell(
          onTap: onLoad,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 26,
                  color: colors.textMuted,
                ),
                const SizedBox(height: 6),
                Text(
                  'Image not loaded',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tap to load',
                  style: TextStyle(
                    color: colors.textFaint,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ImagePreviewScreen extends StatelessWidget {
  const ImagePreviewScreen({
    super.key,
    required this.imageUrl,
    this.altText,
  });

  final String imageUrl;
  final String? altText;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          altText == null || altText!.isEmpty ? 'Image' : altText!,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      body: InteractiveViewer(
        minScale: 0.8,
        maxScale: 4,
        child: Center(
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) => const CircularProgressIndicator(),
            errorWidget: (context, url, error) => const Text(
              'Image unavailable',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}
