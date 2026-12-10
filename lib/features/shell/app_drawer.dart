import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/relative_time.dart';
import '../../widgets/avatars.dart';
import '../auth/login_screen.dart';
import '../communities/communities_controller.dart';
import '../community/community_screen.dart';
import '../profile/profile_screen.dart';
import '../saved/saved_posts_screen.dart';
import '../settings/settings_screen.dart';
import 'remmy_app_bar.dart';
import 'session_controller.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    required this.session,
    required this.onSelectTab,
  });

  final SessionController session;
  final ValueChanged<int> onSelectTab;

  void _closeThen(BuildContext context, VoidCallback action) {
    final navigator = Navigator.of(context);
    navigator.pop();
    action();
  }

  void _openCommunity(BuildContext context, CommunitySummary community) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => CommunityScreen(
          communityId: community.id,
          communityName: community.name,
        ),
      ),
    );
  }

  Future<void> _signIn(BuildContext context) async {
    final navigator = Navigator.of(context);
    navigator.pop();
    await navigator.push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _signOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content:
            const Text('The session token will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await session.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = session.myUser;
    final unread = session.unread;
    final communities = context.watch<CommunitiesController>();

    return Drawer(
      backgroundColor: context.colors.background,
      child: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: RemmyWordmark(fontSize: 24),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Material(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: user == null
                      ? null
                      : () => _closeThen(
                            context,
                            () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const ProfileScreen(),
                              ),
                            ),
                          ),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.colors.border),
                    ),
                    child: Row(
                      children: [
                        user == null
                            ? Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: context.colors.surfaceRaised,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: context.colors.borderStrong),
                                ),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  size: 20,
                                  color: context.colors.textMuted,
                                ),
                              )
                            : ProfileButton(
                                session: session,
                                size: 40,
                                onTap: () => _closeThen(
                                  context,
                                  () => Navigator.of(context).push<void>(
                                    MaterialPageRoute(
                                      builder: (_) => const ProfileScreen(),
                                    ),
                                  ),
                                ),
                              ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.person.displayNameOrName ??
                                    'Browsing anonymously',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.colors.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user == null
                                    ? session.instanceHost
                                    : 'u/${user.person.name} · View profile',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.colors.textMuted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (user == null)
                          TextButton(
                            onPressed: () => _signIn(context),
                            child: const Text('Sign in'),
                          )
                        else
                          IconButton(
                            tooltip: 'Sign out',
                            onPressed: () => _signOut(context),
                            icon: Icon(
                              Icons.logout_rounded,
                              size: 19,
                              color: context.colors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    onTap: () => _closeThen(context, () => onSelectTab(0)),
                  ),
                  _DrawerItem(
                    icon: Icons.travel_explore_rounded,
                    label: 'Discover',
                    onTap: () => _closeThen(context, () => onSelectTab(1)),
                  ),
                  _DrawerItem(
                    icon: Icons.add_box_outlined,
                    label: 'Create post',
                    onTap: () => _closeThen(context, () => onSelectTab(2)),
                  ),
                  _DrawerItem(
                    icon: Icons.forum_outlined,
                    label: 'Chat',
                    badge: unread.privateMessages,
                    onTap: () => _closeThen(context, () => onSelectTab(3)),
                  ),
                  _DrawerItem(
                    icon: Icons.inbox_outlined,
                    label: 'Inbox',
                    badge: unread.inboxTotal,
                    onTap: () => _closeThen(context, () => onSelectTab(4)),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Divider(height: 1),
                  ),
                  _DrawerCommunities(
                    communities: communities,
                    signedIn: user != null,
                    onOpenCommunity: (community) =>
                        _openCommunity(context, community),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: TextButton.icon(
                      onPressed: () => _closeThen(
                        context,
                        () => onSelectTab(1),
                      ),
                      icon: const Icon(Icons.travel_explore_rounded, size: 17),
                      label: const Text('Browse communities'),
                      style: TextButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Divider(height: 1),
                  ),
                  _DrawerItem(
                    icon: Icons.bookmark_border_rounded,
                    label: 'Saved posts',
                    onTap: () => _closeThen(
                      context,
                      () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const SavedPostsScreen(),
                        ),
                      ),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.person_outline_rounded,
                    label: 'Profile',
                    onTap: () => _closeThen(
                      context,
                      () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const ProfileScreen(),
                        ),
                      ),
                    ),
                  ),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () => _closeThen(
                      context,
                      () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: Row(
                children: [
                  Icon(
                    Icons.public_rounded,
                    size: 13,
                    color: context.colors.textFaint,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      session.instanceHost.isEmpty
                          ? 'No instance connected'
                          : session.instanceHost,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.colors.textFaint,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  Text(
                    'Lemmy v3',
                    style: TextStyle(
                      color: context.colors.textFaint,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Icon(icon, size: 20, color: context.colors.textSecondary),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: context.colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (badge > 0)
                  Container(
                    constraints:
                        const BoxConstraints(minWidth: 17, minHeight: 17),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: context.colors.accent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badge > 99 ? '99+' : '$badge',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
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

class _DrawerSectionLabel extends StatelessWidget {
  const _DrawerSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 6),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: context.colors.textFaint,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _DrawerCommunity extends StatelessWidget {
  const _DrawerCommunity({
    required this.community,
    required this.favorite,
    required this.onTap,
    this.onStarTap,
  });

  final CommunitySummary community;
  final bool favorite;
  final VoidCallback onTap;
  final VoidCallback? onStarTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Row(
            children: [
              CommunityAvatar(
                name: community.name,
                imageUrl: community.icon,
                size: 26,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'c/${community.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.colors.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (community.subscribers > 0)
                      Text(
                        '${RelativeTime.compactCount(community.subscribers)} members',
                        style: TextStyle(
                          color: context.colors.textFaint,
                          fontSize: 9.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (onStarTap != null)
                IconButton(
                  tooltip:
                      favorite ? 'Remove from favorites' : 'Add to favorites',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 34, minHeight: 34),
                  onPressed: onStarTap,
                  icon: Icon(
                    favorite ? Icons.star_rounded : Icons.star_border_rounded,
                    size: 19,
                    color: favorite
                        ? context.colors.accent
                        : context.colors.textFaint,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Favorites + joined communities for the drawer: quick starring on every
/// row, a local search field, and a 15-row cap with "show all" expansion
/// per section.
class _DrawerCommunities extends StatefulWidget {
  const _DrawerCommunities({
    required this.communities,
    required this.signedIn,
    required this.onOpenCommunity,
  });

  final CommunitiesController communities;
  final bool signedIn;
  final ValueChanged<CommunitySummary> onOpenCommunity;

  @override
  State<_DrawerCommunities> createState() => _DrawerCommunitiesState();
}

class _DrawerCommunitiesState extends State<_DrawerCommunities> {
  static const int _cap = 15;

  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _showAllFavorites = false;
  bool _showAllJoined = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(CommunitySummary c) {
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return c.name.toLowerCase().contains(q) ||
        c.title.toLowerCase().contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final communities = widget.communities;
    final favoriteIds = communities.favorites.map((i) => i.id).toSet();
    final allFavorites =
        communities.favorites.where(_matches).toList(growable: false);
    final allJoined = communities.joined
        .where((i) => !favoriteIds.contains(i.id) && _matches(i))
        .toList(growable: false);
    final searching = _query.trim().isNotEmpty;
    final hasAny =
        communities.favorites.isNotEmpty || communities.joined.isNotEmpty;

    final favoritesVisible = (searching || _showAllFavorites)
        ? allFavorites
        : allFavorites.take(_cap).toList(growable: false);
    final joinedVisible = (searching || _showAllJoined)
        ? allJoined
        : allJoined.take(_cap).toList(growable: false);

    Widget starRow(CommunitySummary c, bool fav) => _DrawerCommunity(
          community: c,
          favorite: fav,
          onTap: () => widget.onOpenCommunity(c),
          onStarTap: () => communities.toggleFavorite(c),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasAny)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 17),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
                hintText: 'Search your communities',
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
        if (allFavorites.isNotEmpty) ...[
          const _DrawerSectionLabel('Favorites'),
          for (final c in favoritesVisible) starRow(c, true),
          if (!searching && allFavorites.length > _cap)
            _SeeMoreButton(
              expanded: _showAllFavorites,
              total: allFavorites.length,
              onTap: () =>
                  setState(() => _showAllFavorites = !_showAllFavorites),
            ),
        ],
        _DrawerSectionLabel(
          widget.signedIn ? 'Joined communities' : 'Your communities',
        ),
        if (searching && allFavorites.isEmpty && allJoined.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
            child: Text(
              'No communities match "$_query".',
              style: TextStyle(
                color: context.colors.textFaint,
                fontSize: 10.5,
                height: 1.4,
              ),
            ),
          )
        else if (allJoined.isEmpty && allFavorites.isEmpty && !searching)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 8),
            child: Text(
              widget.signedIn
                  ? 'Join communities to see them here.'
                  : 'Sign in to see the communities you follow.',
              style: TextStyle(
                color: context.colors.textFaint,
                fontSize: 10.5,
                height: 1.4,
              ),
            ),
          )
        else ...[
          for (final c in joinedVisible) starRow(c, false),
          if (!searching && allJoined.length > _cap)
            _SeeMoreButton(
              expanded: _showAllJoined,
              total: allJoined.length,
              onTap: () => setState(() => _showAllJoined = !_showAllJoined),
            ),
        ],
      ],
    );
  }
}

class _SeeMoreButton extends StatelessWidget {
  const _SeeMoreButton({
    required this.expanded,
    required this.total,
    required this.onTap,
  });

  final bool expanded;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 2),
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        icon: Icon(
          expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
          size: 17,
        ),
        label: Text(
          expanded ? 'Show less' : 'See all $total communities',
        ),
      ),
    );
  }
}
