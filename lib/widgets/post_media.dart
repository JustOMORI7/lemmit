import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Full-bleed post image with a fixed aspect ratio in feeds.
class PostMedia extends StatelessWidget {
  const PostMedia({
    super.key,
    required this.imageUrl,
    this.aspectRatio = 16 / 9,
    this.altText,
    this.onTap,
  });

  final String imageUrl;
  final double aspectRatio;
  final String? altText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return Semantics(
      image: true,
      label: altText == null || altText!.isEmpty ? 'Post image' : altText,
      child: AspectRatio(
        aspectRatio: aspectRatio,
        child: GestureDetector(
          onTap: onTap,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            memCacheWidth: (width * dpr).clamp(320, 1800).round(),
            fadeInDuration: const Duration(milliseconds: 180),
            placeholder: (context, url) => const ColoredBox(
              color: AppColors.surfaceRaised,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            errorWidget: (context, url, error) => const ColoredBox(
              color: AppColors.surfaceRaised,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      color: AppColors.textMuted,
                      size: 30,
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Image unavailable',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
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
