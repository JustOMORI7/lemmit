import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/api/api_exception.dart';
import '../data/repositories/lemmy_repository.dart';
import '../l10n/app_localizations.dart';

/// Cursor-aware Markdown insertion helpers for text composers.
abstract final class MarkdownInsert {
  static void insertAtCursor(TextEditingController controller, String text) {
    final selection = controller.selection;
    final start = selection.isValid ? selection.start : controller.text.length;
    final end = selection.isValid ? selection.end : start;
    final newText = controller.text.replaceRange(start, end, text);
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + text.length),
    );
  }

  static void wrapSelection(
    TextEditingController controller,
    String before,
    String after,
    String placeholder,
  ) {
    final selection = controller.selection;
    if (!selection.isValid || selection.isCollapsed) {
      final start =
          selection.isValid ? selection.start : controller.text.length;
      final inserted = '$before$placeholder$after';
      final newText = controller.text.replaceRange(start, start, inserted);
      controller.value = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start + before.length,
          extentOffset: start + before.length + placeholder.length,
        ),
      );
      return;
    }
    final selected = controller.text.substring(selection.start, selection.end);
    final wrapped = '$before$selected$after';
    final newText = controller.text.replaceRange(
      selection.start,
      selection.end,
      wrapped,
    );
    controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: selection.start + wrapped.length,
      ),
    );
  }

  static void insertLink(
    TextEditingController controller, {
    required String text,
    required String url,
  }) {
    final selection = controller.selection;
    final selected = selection.isValid && !selection.isCollapsed
        ? controller.text.substring(selection.start, selection.end)
        : '';
    final label = selected.isNotEmpty ? selected : (text.isEmpty ? url : text);
    insertAtCursor(controller, '[$label]($url)');
  }

  static void insertImage(
    TextEditingController controller, {
    required String url,
    String alt = '',
  }) {
    insertAtCursor(controller, '![${alt.trim()}]($url)');
  }
}

/// Small Reddit-style formatting toolbar for Markdown composers: bold,
/// italic, code, strikethrough, link insertion, and image upload+embed.
class MarkdownToolbar extends StatefulWidget {
  const MarkdownToolbar({
    super.key,
    required this.controller,
    this.enabled = true,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  State<MarkdownToolbar> createState() => _MarkdownToolbarState();
}

class _MarkdownToolbarState extends State<MarkdownToolbar> {
  bool _uploading = false;

  Future<void> _pickAndInsertImage() async {
    if (_uploading || !widget.enabled) return;
    final l = AppLocalizations.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l.gallerySource),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(l.cameraSource),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final url = await context.read<LemmyRepository>().uploadImage(
            bytes: bytes,
            filename: picked.name,
          );
      if (!mounted) return;
      MarkdownInsert.insertImage(widget.controller, url: url);
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyLocalized(AppLocalizations.of(context), error)),
        ),
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _insertLinkDialog() async {
    if (!widget.enabled) return;
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final selection = controller.selection;
    final preselected = selection.isValid && !selection.isCollapsed
        ? controller.text.substring(selection.start, selection.end)
        : '';
    final textCtrl = TextEditingController(text: preselected);
    final urlCtrl = TextEditingController();
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.insertLink),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: textCtrl,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l.linkTextLabel,
                hintText: preselected.isEmpty ? l.linkUrlLabel : preselected,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: urlCtrl,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l.linkUrlLabel,
                hintText: 'https://…',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
                context, (textCtrl.text.trim(), urlCtrl.text.trim())),
            child: Text(l.insertLink),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    urlCtrl.dispose();
    if (result == null || result.$2.isEmpty) return;
    MarkdownInsert.insertLink(
      widget.controller,
      text: result.$1,
      url: result.$2,
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 19),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      visualDensity: VisualDensity.compact,
      onPressed: widget.enabled ? onPressed : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _toolButton(
          icon: Icons.format_bold_rounded,
          tooltip: l.bold,
          onPressed: () => MarkdownInsert.wrapSelection(
            widget.controller,
            '**',
            '**',
            'bold',
          ),
        ),
        _toolButton(
          icon: Icons.format_italic_rounded,
          tooltip: l.italic,
          onPressed: () => MarkdownInsert.wrapSelection(
            widget.controller,
            '*',
            '*',
            'italic',
          ),
        ),
        _toolButton(
          icon: Icons.code_rounded,
          tooltip: l.code,
          onPressed: () =>
              MarkdownInsert.wrapSelection(widget.controller, '`', '`', 'code'),
        ),
        _toolButton(
          icon: Icons.format_strikethrough_rounded,
          tooltip: l.strikethrough,
          onPressed: () => MarkdownInsert.wrapSelection(
            widget.controller,
            '~~',
            '~~',
            'text',
          ),
        ),
        _toolButton(
          icon: Icons.link_rounded,
          tooltip: l.linkAction,
          onPressed: _insertLinkDialog,
        ),
        _uploading
            ? const SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            : _toolButton(
                icon: Icons.image_outlined,
                tooltip: l.imageAction,
                onPressed: _pickAndInsertImage,
              ),
      ],
    );
  }
}

/// Uploads an image picked from gallery/camera and returns its hosted URL.
/// Shared by the post-image attach flows. Throws on failure (callers show a
/// localized snack).
Future<String> pickAndUploadImage(BuildContext context) async {
  final repository = context.read<LemmyRepository>();
  final l = AppLocalizations.of(context);
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l.gallerySource),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: Text(l.cameraSource),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
        ],
      ),
    ),
  );
  if (source == null) {
    throw const _UploadCancelled();
  }
  final picked = await ImagePicker().pickImage(source: source);
  if (picked == null) {
    throw const _UploadCancelled();
  }
  final bytes = await picked.readAsBytes();
  return repository.uploadImage(
    bytes: bytes,
    filename: picked.name,
  );
}

class _UploadCancelled implements Exception {
  const _UploadCancelled();
}

bool isUploadCancelled(Object error) => error is _UploadCancelled;
