import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/relative_time.dart';
import '../../data/models/community.dart';
import '../../data/models/enums.dart';
import '../../data/models/post.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../../widgets/avatars.dart';
import '../../widgets/markdown_view.dart';
import '../../widgets/post_card.dart';
import '../../widgets/state_views.dart';
import '../auth/auth_gate.dart';
import '../home/post_feed_controller.dart';
import '../post/post_detail_screen.dart';
import '../profile/profile_screen.dart';
import '../profile/user_profile_screen.dart';
import '../shell/lemmit_app_bar.dart';
import '../shell/session_controller.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    this.communityId,
    this.communityName,
  }) : assert(communityId != null || communityName != null);

  final int? communityId;
  final String? communityName;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  CommunityView? _community;
  PostFeedController? _feed;
  final ScrollController _scroll = ScrollController();
  bool _loading = true;
  bool _changingSubscription = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    _feed?.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 700) {
      _feed?.loadMore();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repository = context.read<LemmyRepository>();
      final community = await repository.getCommunity(
        id: widget.communityId,
        name: widget.communityName,
      );
      if (!mounted) return;
      final feed = PostFeedController(
        repository: repository,
        session: context.read<SessionController>(),
        communityId: community.community.id,
      );
      feed.loadInitial();
      setState(() {
        _community = community;
        _feed = feed;
        _loading = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  Future<void> _toggleSubscription() async {
    final community = _community;
    if (community == null || _changingSubscription) return;
    final session = context.read<SessionController>();
    final allowed = await requireAuthentication(
      context,
      session,
      action: 'follow communities',
    );
    if (!allowed || !mounted) return;
    final target = !community.isSubscribed;
    setState(() {
      _changingSubscription = true;
      _community = community.copyWith(
        subscription: target
            ? SubscriptionState.subscribed
            : SubscriptionState.notSubscribed,
        counts: community.counts,
      );
    });
    try {
      final updated = await context
          .read<LemmyRepository>()
          .followCommunity(community.community.id, target);
      if (!mounted) return;
      setState(() {
        _community = updated;
        _changingSubscription = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _community = community;
        _changingSubscription = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.friendly(error))),
      );
    }
  }

  void _openPost(PostView post) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(
          postId: post.post.id,
          initialPost: post,
          onPostChanged: _feed?.replacePost,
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

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final title =
        _community?.community.name ?? widget.communityName ?? 'Community';

    return Scaffold(
      appBar: DetailAppBar(
        title: title,
        session: session,
        onProfile: _openProfile,
      ),
      body: _buildBody(session),
    );
  }

  Widget _buildBody(SessionController session) {
    if (_loading) {
      return const LoadingView(message: 'Loading community…');
    }
    if (_error != null || _community == null) {
      return ErrorView(
        message: ApiException.friendly(_error ?? 'Community unavailable'),
        onRetry: _load,
      );
    }
    final community = _community!;
    if (community.community.isNsfw) {
      return const EmptyView(
        icon: Icons.visibility_off_outlined,
        title: 'Community hidden',
        message: 'NSFW communities are hidden in lemmit.',
      );
    }
    final feed = _feed;
    final banner = community.community.banner;

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      onRefresh: () async {
        await Future.wait([_load(), feed?.refresh() ?? Future.value()]);
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _CommunityHeader(
                  community: community,
                  banner: banner,
                  changing: _changingSubscription,
                  onToggle: _toggleSubscription,
                ),
              ),
              if (feed == null)
                const SliverToBoxAdapter(
                  child: LoadingView(message: 'Loading posts…'),
                )
              else
                ..._buildFeedSlivers(feed, session),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFeedSlivers(
    PostFeedController feed,
    SessionController session,
  ) {
    if (feed.initialLoading && feed.posts.isEmpty) {
      return const [
        SliverToBoxAdapter(child: LoadingView(message: 'Loading posts…')),
      ];
    }
    if (feed.error != null && feed.posts.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: ErrorView(
            message: ApiException.friendly(feed.error!),
            onRetry: feed.loadInitial,
          ),
        ),
      ];
    }
    if (feed.posts.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: EmptyView(
            icon: Icons.forum_outlined,
            title: 'No posts yet',
            message: 'This community has no visible posts right now.',
          ),
        ),
      ];
    }
    return [
      SliverList.builder(
        itemCount: feed.posts.length,
        itemBuilder: (context, index) {
          final post = feed.posts[index];
          return PostCard(
            key: ValueKey(post.post.id),
            post: post,
            session: session,
            onOpen: () => _openPost(post),
            onComments: () => _openPost(post),
            onCommunityTap: () {},
            onUserTap: () => _openUser(post),
            onVote: (direction) async {
              final allowed = await requireAuthentication(
                context,
                session,
                action: 'vote on posts',
              );
              if (!allowed || !mounted) return;
              try {
                await feed.vote(post, direction);
              } on Object catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ApiException.friendly(error))),
                );
              }
            },
            onSave: () async {
              final allowed = await requireAuthentication(
                context,
                session,
                action: 'save posts',
              );
              if (!allowed || !mounted) return;
              try {
                await feed.toggleSave(post);
              } on Object catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ApiException.friendly(error))),
                );
              }
            },
          );
        },
      ),
      SliverToBoxAdapter(
        child: feed.loadingMore
            ? const ListFooterLoading()
            : feed.loadMoreError != null
                ? LoadMoreError(
                    message: ApiException.friendly(feed.loadMoreError!),
                    onRetry: feed.loadMore,
                  )
                : const SizedBox(height: 8),
      ),
    ];
  }
}

class _CommunityHeader extends StatelessWidget {
  const _CommunityHeader({
    required this.community,
    required this.banner,
    required this.changing,
    required this.onToggle,
  });

  final CommunityView community;
  final String? banner;
  final bool changing;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final description = community.community.description?.trim() ?? '';
    final subscribed = community.isSubscribed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (banner != null)
          SizedBox(
            height: 118,
            child: CachedNetworkImage(
              imageUrl: banner!,
              fit: BoxFit.cover,
              placeholder: (context, url) =>
                  const ColoredBox(color: AppColors.surfaceRaised),
              errorWidget: (context, url, error) =>
                  const ColoredBox(color: AppColors.surfaceRaised),
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, banner == null ? 18 : 0, 16, 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.background,
                    width: 3,
                  ),
                ),
                child: CommunityAvatar(
                  name: community.community.name,
                  imageUrl: community.community.icon,
                  size: 58,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        community.community.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'c/${community.community.name} · ${community.community.instanceLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 38,
                child: FilledButton(
                  onPressed: changing ? null : onToggle,
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        subscribed ? AppColors.surfaceRaised : AppColors.accent,
                    foregroundColor:
                        subscribed ? AppColors.textPrimary : Colors.white,
                    minimumSize: const Size(48, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    side: BorderSide(
                      color: subscribed
                          ? AppColors.borderStrong
                          : AppColors.accent,
                    ),
                  ),
                  child: changing
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : Text(subscribed ? 'Joined' : 'Join'),
                ),
              ),
            ],
          ),
        ),
        if (description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: MarkdownView(
              data: description,
              instanceBase: '',
              compact: true,
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              _CommunityStat(
                value: RelativeTime.compactCount(community.counts.subscribers),
                label: 'members',
              ),
              _CommunityStat(
                value: RelativeTime.compactCount(community.counts.posts),
                label: 'posts',
              ),
              _CommunityStat(
                value: RelativeTime.compactCount(community.counts.comments),
                label: 'comments',
              ),
              _CommunityStat(
                value: RelativeTime.compactCount(
                  community.counts.usersActiveMonth,
                ),
                label: 'active',
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Text(
            'Posts',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CommunityStat extends StatelessWidget {
  const _CommunityStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 10.5),
        ),
      ],
    );
  }
}
