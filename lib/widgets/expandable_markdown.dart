import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import 'markdown_view.dart';

/// Long markdown (community description/rules) shown collapsed to a short
/// peek with a fade, expandable via a small "Show more/less" text button.
class ExpandableMarkdown extends StatefulWidget {
  const ExpandableMarkdown({
    super.key,
    required this.markdown,
    required this.instanceBase,
    this.collapsedHeight = 92,
  });

  final String markdown;
  final String instanceBase;
  final double collapsedHeight;

  @override
  State<ExpandableMarkdown> createState() => _ExpandableMarkdownState();
}

class _ExpandableMarkdownState extends State<ExpandableMarkdown> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: _expanded
              ? MarkdownView(
                  data: widget.markdown,
                  instanceBase: widget.instanceBase,
                )
              : SizedBox(
                  height: widget.collapsedHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRect(
                          child: MarkdownView(
                            data: widget.markdown,
                            instanceBase: widget.instanceBase,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 36,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                colors.background.withValues(alpha: 0),
                                colors.background,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(48, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(_expanded ? l.showLess : l.showMore),
        ),
      ],
    );
  }
}

/// Plain-text variant for bios: collapsed to [maxLines] with ellipsis.
class ExpandablePlainText extends StatefulWidget {
  const ExpandablePlainText({
    super.key,
    required this.text,
    this.style,
    this.maxLines = 2,
  });

  final String text;
  final TextStyle? style;
  final int maxLines;

  @override
  State<ExpandablePlainText> createState() => _ExpandablePlainTextState();
}

class _ExpandablePlainTextState extends State<ExpandablePlainText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: Text(
            widget.text,
            key: ValueKey(_expanded),
            maxLines: _expanded ? null : widget.maxLines,
            overflow: _expanded ? null : TextOverflow.ellipsis,
            style: widget.style,
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _expanded = !_expanded),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(48, 32),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(_expanded ? l.showLess : l.showMore),
        ),
      ],
    );
  }
}
