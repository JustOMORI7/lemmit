import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/post.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../../widgets/avatars.dart';
import '../../widgets/markdown_toolbar.dart';
import '../../widgets/state_views.dart';
import '../profile/profile_screen.dart';
import '../shell/remmy_app_bar.dart';
import '../shell/session_controller.dart';

/// Edits one of the signed-in user's own posts.
class EditPostScreen extends StatefulWidget {
  const EditPostScreen({super.key, required this.post});

  final PostView post;

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final TextEditingController _url;
  bool _nsfw = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.post.post.name);
    _body = TextEditingController(text: widget.post.post.body);
    _url = TextEditingController(text: widget.post.post.url ?? '');
    _nsfw = widget.post.post.isNsfw;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _url.dispose();
    super.dispose();
  }

  bool _attachingImage = false;

  static bool _isImageUrl(String value) {
    final path = (Uri.tryParse(value.trim())?.path ?? '').toLowerCase();
    return path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.png') ||
        path.endsWith('.gif') ||
        path.endsWith('.webp') ||
        path.endsWith('.avif') ||
        path.contains('/pictrs/image/');
  }

  Future<void> _attachImage() async {
    if (_attachingImage) return;
    setState(() => _attachingImage = true);
    try {
      final url = await pickAndUploadImage(context);
      if (!mounted) return;
      _url.text = url;
    } on Object catch (error) {
      if (!mounted || isUploadCancelled(error)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyLocalized(AppLocalizations.of(context), error)),
        ),
      );
    } finally {
      if (mounted) setState(() => _attachingImage = false);
    }
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_saving) return;
    if (_title.text.trim().isEmpty) {
      setState(() => _error = l.aTitleRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final updated = await context.read<LemmyRepository>().editPost(
            postId: widget.post.post.id,
            name: _title.text,
            body: _body.text,
            url: _url.text.trim().isEmpty ? '' : _url.text.trim(),
            nsfw: _nsfw,
          );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = friendlyLocalized(AppLocalizations.of(context), error);
      });
    }
  }

  void _openProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => ProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = context.watch<SessionController>();
    final post = widget.post;

    return Scaffold(
      appBar: DetailAppBar(
        title: l.editPostTitle,
        session: session,
        onProfile: _openProfile,
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l.saveAction),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Row(
                  children: [
                    CommunityAvatar(
                      name: post.community.name,
                      imageUrl: post.community.icon,
                      size: 34,
                    ),
                    SizedBox(width: 11),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'c/${post.community.name}',
                          style: TextStyle(
                            color: context.colors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          l.communityCannotChange,
                          style: TextStyle(
                            color: context.colors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: 20),
                TextField(
                  controller: _title,
                  enabled: !_saving,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.titleLabel,
                    hintText: l.whatPostAbout,
                  ),
                ),
                SizedBox(height: 6),
                TextField(
                  controller: _url,
                  enabled: !_saving,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l.urlOptionalLabel,
                    hintText: 'https://…',
                    suffixIcon: IconButton(
                      tooltip: l.addImage,
                      onPressed: _attachingImage ? null : _attachImage,
                      icon: _attachingImage
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.image_outlined, size: 20),
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _url,
                  builder: (context, value, _) {
                    final text = value.text.trim();
                    if (text.isEmpty || !_isImageUrl(text)) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: text,
                              height: 150,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.high,
                              placeholder: (context, url) => Container(
                                height: 150,
                                color: context.colors.surfaceRaised,
                              ),
                              errorWidget: (context, url, error) =>
                                  const SizedBox.shrink(),
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: IconButton(
                              tooltip: l.removeImage,
                              onPressed: () => _url.clear(),
                              style: IconButton.styleFrom(
                                backgroundColor: context.colors.background
                                    .withValues(alpha: 0.7),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                SizedBox(height: 6),
                TextField(
                  controller: _body,
                  enabled: !_saving,
                  minLines: 5,
                  maxLines: 12,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.bodyMarkdownOptional,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 6),
                MarkdownToolbar(controller: _body, enabled: !_saving),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.markAsNsfw),
                  subtitle: Text(
                    l.sensitiveContentSubtitle,
                    style: TextStyle(fontSize: 11),
                  ),
                  value: _nsfw,
                  onChanged:
                      _saving ? null : (value) => setState(() => _nsfw = value),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  ErrorView(compact: true, message: _error!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
