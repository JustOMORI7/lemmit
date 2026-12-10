import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/post.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../../widgets/avatars.dart';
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
                  ),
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
                SizedBox(height: 6),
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
