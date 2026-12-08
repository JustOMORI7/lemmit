import 'package:material_ui/material_ui.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme/app_colors.dart';

class LinkHandler {
  const LinkHandler._();

  static Future<void> open(
    BuildContext context,
    String? href, {
    required String instanceBase,
  }) async {
    if (href == null || href.trim().isEmpty) return;
    final resolved = _resolve(href.trim(), instanceBase);
    final uri = Uri.tryParse(resolved);
    if (uri == null ||
        !(uri.scheme == 'https' ||
            uri.scheme == 'http' ||
            uri.scheme == 'mailto')) {
      _notify(context, 'This link type is not supported.');
      return;
    }
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      _notify(context, 'Could not open the link.');
    }
  }

  static String _resolve(String href, String instanceBase) {
    if (href.startsWith('#')) return instanceBase;
    if (href.startsWith('//')) return 'https:$href';
    if (href.startsWith('/')) return '$instanceBase$href';
    if (!href.contains('://') && !href.startsWith('mailto:')) {
      return '$instanceBase/$href';
    }
    return href;
  }

  static void _notify(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

/// Safe markdown renderer for untrusted federated content.
///
/// Images inside markdown are never loaded automatically; they render as a
/// link placeholder that requires an explicit tap. This prevents tracking
/// pixels and unexpected media (including unlabeled sensitive content) from
/// loading in feeds.
class MarkdownView extends StatelessWidget {
  const MarkdownView({
    super.key,
    required this.data,
    required this.instanceBase,
    this.selectable = false,
    this.compact = false,
  });

  final String data;
  final String instanceBase;
  final bool selectable;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme;
    final bodyStyle = (compact ? base.bodySmall : base.bodyMedium)?.copyWith(
      color: compact ? AppColors.textSecondary : AppColors.textSecondary,
      height: 1.5,
    );

    return MarkdownBody(
      data: data,
      selectable: selectable,
      shrinkWrap: true,
      fitContent: true,
      onTapLink: (text, href, title) {
        LinkHandler.open(context, href, instanceBase: instanceBase);
      },
      sizedImageBuilder: (config) {
        final uri = config.uri;
        final alt = config.alt;
        final host = uri.host.isEmpty ? 'link' : uri.host;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => LinkHandler.open(
              context,
              uri.toString(),
              instanceBase: instanceBase,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.image_outlined,
                    size: 17,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      alt == null || alt.isEmpty
                          ? 'Image on $host'
                          : 'Image: $alt',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      styleSheet: MarkdownStyleSheet(
        p: bodyStyle,
        pPadding: EdgeInsets.zero,
        a: bodyStyle?.copyWith(
          color: AppColors.accent,
          decoration: TextDecoration.underline,
          decorationColor: AppColors.accent.withValues(alpha: 0.5),
        ),
        strong: bodyStyle?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        em: bodyStyle?.copyWith(fontStyle: FontStyle.italic),
        del: bodyStyle?.copyWith(decoration: TextDecoration.lineThrough),
        blockquote: bodyStyle?.copyWith(
          color: AppColors.textMuted,
          fontStyle: FontStyle.italic,
        ),
        blockquoteDecoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.borderStrong, width: 3),
          ),
        ),
        blockquotePadding: const EdgeInsets.only(left: 12, top: 2, bottom: 2),
        code: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 12,
          fontFamily: 'monospace',
          backgroundColor: AppColors.surfaceRaised,
        ),
        codeblockDecoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        codeblockPadding: const EdgeInsets.all(12),
        h1: base.titleLarge,
        h1Padding: EdgeInsets.zero,
        h2: base.titleMedium,
        h2Padding: EdgeInsets.zero,
        h3: base.titleSmall,
        h3Padding: EdgeInsets.zero,
        h4: base.bodyLarge,
        h4Padding: EdgeInsets.zero,
        h5: base.bodyMedium,
        h5Padding: EdgeInsets.zero,
        h6: base.bodySmall,
        h6Padding: EdgeInsets.zero,
        img: bodyStyle,
        checkbox: (bodyStyle ?? const TextStyle()).copyWith(
          color: AppColors.accent,
          fontSize: 13,
        ),
        listIndent: 20,
        listBullet: bodyStyle,
        listBulletPadding: const EdgeInsets.only(right: 6),
        tableHead: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        tableBody: bodyStyle,
        tableHeadAlign: TextAlign.center,
        tablePadding: const EdgeInsets.only(bottom: 4),
        tableBorder: TableBorder.all(color: AppColors.border),
        tableColumnWidth: const FlexColumnWidth(),
        tableCellsPadding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        tableCellsDecoration: const BoxDecoration(),
        horizontalRuleDecoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        blockSpacing: compact ? 6 : 8,
      ),
    );
  }
}

/// Lightweight plain-text preview for feed cards.
String plainTextPreview(String markdown, {int maxLength = 320}) {
  var text = markdown
      .replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '')
      .replaceAllMapped(
        RegExp(r'\[([^\]]+)\]\([^)]*\)'),
        (match) => match.group(1) ?? '',
      )
      .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*>\s?', multiLine: true), '')
      .replaceAll(RegExp(r'[*_~`]{1,3}'), '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  if (text.length > maxLength) {
    text = '${text.substring(0, maxLength).trimRight()}…';
  }
  return text;
}
