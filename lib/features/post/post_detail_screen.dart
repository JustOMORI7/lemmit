import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/relative_time.dart';
import '../../data/models/comment.dart';
import '../../data/models/enums.dart';
import '../../data/models/post.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../../widgets/action_pills.dart';
import '../../widgets/avatars.dart';
import '../../widgets/markdown_view.dart';
import '../../widgets/post_media.dart';
import '../../widgets/state_views.dart';
import '../auth/auth_gate.dart';
import '../community/community_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/user_profile_screen.dart';
import '../shell/lemmit_app_bar.dart';
import '../shell/session_controller.dart';
import 'comments_controller.dart';

class PostDetailScreen extends StatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.postId,
    this.initialPost,
    this.onPostChanged,
  });

  final int postId;
  final PostView? initialPost;
  final ValueChanged<PostView>? onPostChanged;

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _CommentRowData {
  const _CommentRowData({required this.node, required this.depth});

  final CommentNode node;
  final int depth;
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late final CommentsController _comments;
  late final ScrollController _scroll;
  final TextEditingController _composer = TextEditingController();
  final FocusNode _composerFocus = FocusNode();
  final GlobalKey _commentsHeaderKey = GlobalKey();

  PostView? _post;
  bool _loadingPost = false;
  Object? _postError;
  int? _replyToId;
  String? _replyToName;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _post = widget.initialPost;
    _loadingPost = _post == null;
    _scroll = ScrollController();
    _comments = CommentsController(
      repository: context.read<LemmyRepository>(),
      session: context.read<SessionController>(),
      postId: widget.postId,
    );
    _comments.load();
    if (_post == null) {
      _loadPost();
    }
  }

  @override
  void dispose() {
    _composer.dispose();
    _composerFocus.dispose();
    _scroll.dispose();
    _comments.dispose();
    super.dispose();
  }

  Future<void> _loadPost() async {
    setState(() {
      _loadingPost = true;
      _postError = null;
    });
    try {
      final post = await context.read<LemmyRepository>().getPost(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = post;
        _loadingPost = false;
      });
      widget.onPostChanged?.call(post);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingPost = false;
        _postError = error;
      });
    }
  }

  void _applyPost(PostView post) {
    if (!mounted) return;
    setState(() => _post = post);
    widget.onPostChanged?.call(post);
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(ApiException.friendly(error))),
    );
  }

  Future<bool> _ensureSignedIn(String action) {
    return requireAuthentication(
      context,
      context.read<SessionController>(),
      action: action,
    );
  }

  Future<void> _votePost(int direction) async {
    final post = _post;
    if (post == null) return;
    if (!await _ensureSignedIn('vote on posts') || !mounted) return;
    final newVote = post.myVote == direction ? 0 : direction;
    final delta = newVote - post.myVote;
    final optimistic = post.copyWith(
      myVote: newVote,
      counts: post.counts.copyWith(score: post.counts.score + delta),
    );
    _applyPost(optimistic);
    try {
      final updated =
          await context.read<LemmyRepository>().votePost(post.post.id, newVote);
      _applyPost(updated);
    } on Object catch (error) {
      _applyPost(post);
      _showError(error);
    }
  }

  Future<void> _savePost() async {
    final post = _post;
    if (post == null) return;
    if (!await _ensureSignedIn('save posts') || !mounted) return;
    final target = !post.saved;
    _applyPost(post.copyWith(saved: target));
    try {
      final updated =
          await context.read<LemmyRepository>().savePost(post.post.id, target);
      _applyPost(updated);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(target ? 'Post saved' : 'Post removed from saved')),
      );
    } on Object catch (error) {
      _applyPost(post);
      _showError(error);
    }
  }

  Future<void> _voteComment(CommentView comment, int direction) async {
    if (!await _ensureSignedIn('vote on comments') || !mounted) return;
    try {
      await _comments.vote(comment, direction);
    } on Object catch (error) {
      _showError(error);
    }
  }

  Future<void> _saveComment(CommentView comment) async {
    if (!await _ensureSignedIn('save comments') || !mounted) return;
    try {
      await _comments.toggleSave(comment);
    } on Object catch (error) {
      _showError(error);
    }
  }

  void _startReply(CommentView? comment) {
    setState(() {
      _replyToId = comment?.comment.id;
      _replyToName = comment?.creator.name;
    });
    _composerFocus.requestFocus();
  }

  void _cancelReply() {
    setState(() {
      _replyToId = null;
      _replyToName = null;
    });
    _composerFocus.unfocus();
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;
    if (!await _ensureSignedIn('comment') || !mounted) return;
    setState(() => _sending = true);
    try {
      await _comments.reply(
        content: text,
        postId: widget.postId,
        parentId: _replyToId,
      );
      if (!mounted) return;
      _composer.clear();
      _cancelReply();
      final post = _post;
      if (post != null) {
        _applyPost(
          post.copyWith(
            counts: post.counts.copyWith(comments: post.counts.comments + 1),
          ),
        );
      }
    } on Object catch (error) {
      _showError(error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openExternal(String? url) async {
    if (url == null || url.isEmpty) return;
    final session = context.read<SessionController>();
    await LinkHandler.open(
      context,
      url,
      instanceBase: session.instanceUrl ?? '',
    );
  }

  void _openCommunity(PostView post) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CommunityScreen(
          communityId: post.community.id,
          communityName: post.community.name,
        ),
      ),
    );
  }

  void _openUser(PostView post) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => UserProfileScreen(person: post.creator),
      ),
    );
  }

  void _openProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  void _scrollToComments() {
    final context = _commentsHeaderKey.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      alignment: 0,
    );
  }

  List<_CommentRowData> _flattenComments() {
    final rows = <_CommentRowData>[];
    void walk(List<CommentNode> nodes, int depth) {
      for (final node in nodes) {
        rows.add(_CommentRowData(node: node, depth: depth));
        if (!_comments.isCollapsed(node.view.comment.id)) {
          walk(node.children, depth + 1);
        }
      }
    }

    walk(_comments.roots, 0);
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();

    return Scaffold(
      appBar: DetailAppBar(
        title: 'Post',
        session: session,
        onProfile: _openProfile,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () {
              _loadPost();
              _comments.refresh();
            },
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: AnimatedBuilder(
              animation: _comments,
              builder: (context, _) => _buildBody(_post, session),
            ),
          ),
          _buildComposer(session),
        ],
      ),
    );
  }

  Widget _buildBody(PostView? post, SessionController session) {
    if (_loadingPost && post == null) {
      return const LoadingView(message: 'Loading post…');
    }
    if (_postError != null && post == null) {
      return ErrorView(
        message: ApiException.friendly(_postError!),
        onRetry: _loadPost,
      );
    }
    if (post == null) {
      return const EmptyView(
        icon: Icons.article_outlined,
        message: 'This post is not available.',
      );
    }
    if (post.isNsfw) {
      return const EmptyView(
        icon: Icons.visibility_off_outlined,
        title: 'Post hidden',
        message: 'NSFW content is hidden in lemmit.',
      );
    }

    final rows = _flattenComments();
    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        await Future.wait([_loadPost(), _comments.refresh()]);
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                  child: _PostHeader(
                post: post,
                session: session,
                onVote: _votePost,
                onSave: _savePost,
                onCommunity: () => _openCommunity(post),
                onUser: () => _openUser(post),
                onComments: _scrollToComments,
                onOpenLink: () => _openExternal(post.post.url),
                onOpenImage: () {
                  final image = post.detailImageUrl;
                  if (image == null) return;
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => ImagePreviewScreen(
                        imageUrl: image,
                        altText: post.post.altText,
                      ),
                    ),
                  );
                },
              )),
              SliverToBoxAdapter(
                child: _CommentsHeader(
                  key: _commentsHeaderKey,
                  controller: _comments,
                  fallbackCount: post.counts.comments,
                  onSort: (sort) => _comments.setSort(sort),
                  onReply: () => _startReply(null),
                ),
              ),
              if (_comments.loading && rows.isEmpty)
                const SliverToBoxAdapter(
                  child: LoadingView(message: 'Loading comments…'),
                )
              else if (_comments.error != null && rows.isEmpty)
                SliverToBoxAdapter(
                  child: ErrorView(
                    compact: true,
                    message: ApiException.friendly(_comments.error!),
                    onRetry: _comments.load,
                  ),
                )
              else if (rows.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 34),
                    child: EmptyView(
                      icon: Icons.mode_comment_outlined,
                      title: 'No comments yet',
                      message: 'Start the conversation below.',
                    ),
                  ),
                )
              else
                SliverList.builder(
                  itemCount: rows.length,
                  itemBuilder: (context, index) {
                    final row = rows[index];
                    return _CommentTile(
                      key: ValueKey(row.node.view.comment.id),
                      node: row.node,
                      depth: row.depth,
                      collapsed: _comments.isCollapsed(
                        row.node.view.comment.id,
                      ),
                      onToggle: () => _comments.toggleCollapsed(
                        row.node.view.comment.id,
                      ),
                      onVote: (direction) =>
                          _voteComment(row.node.view, direction),
                      onReply: () => _startReply(row.node.view),
                      onSave: () => _saveComment(row.node.view),
                      onUser: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              UserProfileScreen(person: row.node.view.creator),
                        ),
                      ),
                      instanceBase: session.instanceUrl ?? '',
                      isPostAuthor: row.node.view.creator.id == post.creator.id,
                    );
                  },
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 22)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildComposer(SessionController session) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: session.isAuthenticated
            ? Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_replyToName != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.reply_rounded,
                              size: 15,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Replying to @$_replyToName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            InkResponse(
                              onTap: _cancelReply,
                              radius: 16,
                              child: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _composer,
                            focusNode: _composerFocus,
                            enabled: !_sending,
                            minLines: 1,
                            maxLines: 5,
                            textCapitalization: TextCapitalization.sentences,
                            keyboardType: TextInputType.multiline,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 13.5,
                            ),
                            decoration: InputDecoration(
                              hintText: _replyToId == null
                                  ? 'Add a comment…'
                                  : 'Write a reply…',
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 42,
                          height: 42,
                          child: FilledButton(
                            onPressed: _sending ? null : _send,
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(42, 42),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13),
                              ),
                            ),
                            child: _sending
                                ? const SizedBox(
                                    width: 17,
                                    height: 17,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.send_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            : Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Sign in to join the conversation.',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () => _ensureSignedIn('comment'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 38),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: const Text('Sign in'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({
    required this.post,
    required this.session,
    required this.onVote,
    required this.onSave,
    required this.onCommunity,
    required this.onUser,
    required this.onComments,
    required this.onOpenLink,
    required this.onOpenImage,
  });

  final PostView post;
  final SessionController session;
  final ValueChanged<int> onVote;
  final VoidCallback onSave;
  final VoidCallback onCommunity;
  final VoidCallback onUser;
  final VoidCallback onComments;
  final VoidCallback onOpenLink;
  final VoidCallback onOpenImage;

  @override
  Widget build(BuildContext context) {
    final body = post.post.body.trim();
    final image = post.detailImageUrl;
    final host = post.externalHost;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onCommunity,
            child: Row(
              children: [
                CommunityAvatar(
                  name: post.community.name,
                  imageUrl: post.community.icon,
                  size: 29,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'c/${post.community.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onTap: onUser,
                        child: Text(
                          'posted by u/${post.creator.name} · ${RelativeTime.long(post.counts.published ?? post.post.published)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            post.post.name,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.26,
              letterSpacing: -0.25,
            ),
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: 12),
            MarkdownView(
              data: body,
              instanceBase: session.instanceUrl ?? '',
              selectable: true,
            ),
          ],
          if (image != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: PostMedia(
                imageUrl: image,
                aspectRatio: post.imageAspectRatio ?? (16 / 9),
                altText: post.post.altText,
                onTap: onOpenImage,
              ),
            ),
          ],
          if (post.post.url != null && host != null) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: onOpenLink,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.open_in_new_rounded,
                      size: 15,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        host,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: AppColors.textFaint,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (post.post.isLocked) ...[
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(Icons.lock_outline_rounded,
                    size: 14, color: AppColors.textMuted),
                SizedBox(width: 6),
                Text(
                  'This post is locked.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 11.5),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 116,
                child: VotePill(
                  score: post.counts.score,
                  myVote: post.myVote,
                  onVote: onVote,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 92,
                child: CountPill(
                  icon: Icons.mode_comment_outlined,
                  count: post.counts.comments,
                  semanticLabel: 'Jump to comments',
                  onTap: onComments,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 56,
                child: IconActionPill(
                  icon: Icons.ios_share_rounded,
                  tooltip: 'Copy link',
                  onTap: post.link.isEmpty
                      ? null
                      : () {
                          Clipboard.setData(ClipboardData(text: post.link));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Link copied')),
                          );
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 56,
                child: IconActionPill(
                  icon: post.saved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  tooltip: post.saved ? 'Unsave' : 'Save',
                  active: post.saved,
                  onTap: onSave,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
        ],
      ),
    );
  }
}

class _CommentsHeader extends StatelessWidget {
  const _CommentsHeader({
    super.key,
    required this.controller,
    required this.fallbackCount,
    required this.onSort,
    required this.onReply,
  });

  final CommentsController controller;
  final int fallbackCount;
  final ValueChanged<CommentSortType> onSort;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 2),
      child: Row(
        children: [
          Text(
            'Comments',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(width: 7),
          Text(
            '${math.max(controller.loadedCount, fallbackCount)}',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: onReply,
            icon: const Icon(Icons.reply_rounded, size: 16),
            label: const Text('Comment'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
          ),
          PopupMenuButton<CommentSortType>(
            tooltip: 'Sort comments',
            initialValue: controller.sort,
            color: AppColors.surfaceRaised,
            onSelected: onSort,
            itemBuilder: (context) => [
              for (final sort in CommentSortType.values)
                PopupMenuItem(
                  value: sort,
                  child: Text(
                    sort.label,
                    style: TextStyle(
                      color: sort == controller.sort
                          ? AppColors.accent
                          : AppColors.textPrimary,
                      fontSize: 13,
                    ),
                  ),
                ),
            ],
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              child: Icon(
                Icons.sort_rounded,
                size: 19,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    super.key,
    required this.node,
    required this.depth,
    required this.collapsed,
    required this.onToggle,
    required this.onVote,
    required this.onReply,
    required this.onSave,
    required this.onUser,
    required this.instanceBase,
    required this.isPostAuthor,
  });

  final CommentNode node;
  final int depth;
  final bool collapsed;
  final VoidCallback onToggle;
  final ValueChanged<int> onVote;
  final VoidCallback onReply;
  final VoidCallback onSave;
  final VoidCallback onUser;
  final String instanceBase;
  final bool isPostAuthor;

  @override
  Widget build(BuildContext context) {
    final view = node.view;
    final comment = view.comment;
    final removed = comment.isRemoved || comment.isDeleted;
    final indent = math.min(depth, 6) * 14.0;
    final scoreColor = view.myVote == 1
        ? AppColors.accent
        : view.myVote == -1
            ? AppColors.downvote
            : AppColors.textMuted;

    return Stack(
      children: [
        if (depth > 0)
          Positioned(
            left: 16 + indent - 9,
            top: 0,
            bottom: 0,
            child: Container(width: 1.4, color: AppColors.border),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(16 + indent, 10, 12, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: onUser,
                    child: UserAvatar(
                      name: view.creator.name,
                      imageUrl: view.creator.avatar,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: onUser,
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              view.creator.displayNameOrName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (view.creatorIsModerator ||
                              view.creatorIsAdmin) ...[
                            const SizedBox(width: 5),
                            const _Badge(
                              label: 'MOD',
                              color: Color(0xFF57A773),
                            ),
                          ],
                          if (isPostAuthor) ...[
                            const SizedBox(width: 5),
                            const _Badge(
                              label: 'OP',
                              color: AppColors.accent,
                            ),
                          ],
                          const SizedBox(width: 5),
                          Text(
                            '· ${RelativeTime.short(comment.published)}',
                            style: const TextStyle(
                              color: AppColors.textFaint,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (node.children.isNotEmpty)
                    Semantics(
                      button: true,
                      label: collapsed ? 'Expand replies' : 'Collapse replies',
                      child: InkResponse(
                        onTap: onToggle,
                        radius: 17,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                collapsed
                                    ? Icons.add_rounded
                                    : Icons.remove_rounded,
                                size: 14,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${node.children.length}',
                                style: const TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (collapsed)
                Padding(
                  padding: const EdgeInsets.only(left: 31, top: 6, bottom: 4),
                  child: Text(
                    '${node.children.length} ${node.children.length == 1 ? 'reply' : 'replies'} hidden',
                    style: const TextStyle(
                      color: AppColors.textFaint,
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.only(left: 31, top: 5),
                  child: removed
                      ? const Text(
                          '[removed by moderator]',
                          style: TextStyle(
                            color: AppColors.textFaint,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      : MarkdownView(
                          data: comment.content,
                          instanceBase: instanceBase,
                          compact: true,
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 26, top: 2),
                  child: Row(
                    children: [
                      _VoteIcon(
                        icon: Icons.arrow_upward_rounded,
                        color: view.myVote == 1
                            ? AppColors.accent
                            : AppColors.textMuted,
                        onTap: () => onVote(1),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          RelativeTime.compactCount(view.counts.score),
                          style: TextStyle(
                            color: scoreColor,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      _VoteIcon(
                        icon: Icons.arrow_downward_rounded,
                        color: view.myVote == -1
                            ? AppColors.downvote
                            : AppColors.textMuted,
                        onTap: () => onVote(-1),
                      ),
                      const SizedBox(width: 6),
                      _CommentAction(
                        icon: Icons.reply_rounded,
                        label: 'Reply',
                        onTap: onReply,
                      ),
                      _CommentAction(
                        icon: view.saved
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        label: view.saved ? 'Saved' : 'Save',
                        active: view.saved,
                        onTap: onSave,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _VoteIcon extends StatelessWidget {
  const _VoteIcon({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }
}

class _CommentAction extends StatelessWidget {
  const _CommentAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? AppColors.accent : AppColors.textMuted,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: active ? AppColors.accent : AppColors.textMuted,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 7.5,
          fontWeight: FontWeight.w800,
          height: 1.1,
        ),
      ),
    );
  }
}
