import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../saved/saved_posts_screen.dart';
import '../settings/settings_screen.dart';
import 'lemmit_app_bar.dart';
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

    return Drawer(
      backgroundColor: AppColors.background,
      child: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 20, 18, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: LemmitWordmark(fontSize: 24),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    user == null
                        ? Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceRaised,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.borderStrong),
                            ),
                            child: const Icon(
                              Icons.person_outline_rounded,
                              size: 20,
                              color: AppColors.textMuted,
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
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user == null
                                ? session.instanceHost
                                : 'u/${user.person.name}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textMuted,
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
                        icon: const Icon(
                          Icons.logout_rounded,
                          size: 19,
                          color: AppColors.textMuted,
                        ),
                      ),
                  ],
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
                  const Icon(
                    Icons.public_rounded,
                    size: 13,
                    color: AppColors.textFaint,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      session.instanceHost.isEmpty
                          ? 'No instance connected'
                          : session.instanceHost,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textFaint,
                        fontSize: 10,
                      ),
                    ),
                  ),
                  const Text(
                    'Lemmy v3',
                    style: TextStyle(
                      color: AppColors.textFaint,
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
                Icon(icon, size: 20, color: AppColors.textSecondary),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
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
                      color: AppColors.accent,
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
