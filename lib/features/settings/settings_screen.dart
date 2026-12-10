import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/config/instances.dart';
import '../../core/settings/app_settings.dart';
import '../../core/notifications/notification_controller.dart';
import '../../core/settings/settings_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/instance_url.dart';
import '../../data/models/enums.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../../core/utils/relative_time.dart';
import '../../widgets/avatars.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../shell/remmy_app_bar.dart';
import '../shell/session_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _signIn() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'The session token will be removed from this device. '
          'Browsing anonymously will still work.',
        ),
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
    if (confirmed != true || !mounted) return;
    await context.read<SessionController>().logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signed out')),
    );
  }

  Future<void> _switchInstance() async {
    final session = context.read<SessionController>();
    final site = await showDialog<bool>(
      context: context,
      builder: (_) => _SwitchInstanceDialog(session: session),
    );
    if (site == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Connected to ${session.instanceHost}. Sign in to use your account.',
          ),
        ),
      );
    }
  }

  void _openPage(Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => page),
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
    final settings = context.watch<SettingsController>();
    final user = session.myUser;
    final site = session.site;

    return Scaffold(
      appBar: DetailAppBar(
        title: 'Settings',
        session: session,
        onProfile: _openProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                const _SectionTitle('Account'),
                _Card(
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: user == null ? _signIn : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              if (user == null)
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: context.colors.surfaceRaised,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: context.colors.borderStrong,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.person_outline_rounded,
                                    color: context.colors.textMuted,
                                    size: 22,
                                  ),
                                )
                              else
                                UserAvatar(
                                  name: user.person.name,
                                  imageUrl: user.person.avatar,
                                  size: 44,
                                ),
                              const SizedBox(width: 13),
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
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user == null
                                          ? 'Tap to sign in'
                                          : 'u/${user.person.name}@${session.instanceHost}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: context.colors.textMuted,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (user == null)
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 19,
                                  color: context.colors.textFaint,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (user != null) ...[
                      const Divider(height: 1),
                      _SettingRow(
                        icon: Icons.logout_rounded,
                        title: 'Sign out',
                        subtitle: 'Remove the session token from this device',
                        destructive: true,
                        onTap: _signOut,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 22),
                const _SectionTitle('Instance'),
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.dns_outlined,
                      title: session.instanceHost.isEmpty
                          ? 'No instance'
                          : session.instanceHost,
                      subtitle: site == null
                          ? 'Not connected'
                          : '${site.name} · Lemmy ${site.version.isEmpty ? 'v3' : site.version}',
                      trailing: site == null
                          ? null
                          : Text(
                              '${RelativeTime.compactCount(site.counts.users)} users',
                              style: TextStyle(
                                color: context.colors.textFaint,
                                fontSize: 10,
                              ),
                            ),
                      onTap: () => _openInstanceSite(context, session),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.swap_horiz_rounded,
                      title: 'Switch instance',
                      subtitle: 'Changing instance clears your current session',
                      onTap: _switchInstance,
                    ),
                  ],
                ),
                const _SectionTitle('Preferences'),
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.palette_outlined,
                      title: 'Appearance',
                      subtitle:
                          '${settings.themeId.label} \u00b7 ${settings.accent.label} \u00b7 ${(settings.fontScale * 100).round()}% text',
                      onTap: () => _openPage(
                        _AppearanceSettingsPage(
                          session: session,
                          onOpenProfile: _openProfile,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.dynamic_feed_outlined,
                      title: 'Feed & content',
                      subtitle:
                          '${settings.defaultListing.label} \u00b7 ${settings.defaultPostSort.label} \u00b7 Sensitive: ${settings.nsfwMode.label}',
                      onTap: () => _openPage(
                        _FeedSettingsPage(
                          session: session,
                          onOpenProfile: _openProfile,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.swipe_rounded,
                      title: 'Gestures',
                      subtitle: settings.swipeEnabled
                          ? 'Right ${settings.postSwipeRight.label} \u00b7 Left ${settings.postSwipeLeft.label}'
                          : 'Off',
                      onTap: () => _openPage(
                        _GesturesSettingsPage(
                          session: session,
                          onOpenProfile: _openProfile,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.notifications_active_outlined,
                      title: 'Notifications',
                      subtitle: settings.notificationsEnabled
                          ? 'Every ${settings.pollMinutes} min${settings.unifiedPushEnabled ? ' \u00b7 UnifiedPush on' : ''}'
                          : 'Off',
                      onTap: () => _openPage(
                        _NotificationsSettingsPage(
                          session: session,
                          onOpenProfile: _openProfile,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.folder_outlined,
                      title: 'Data & privacy',
                      subtitle:
                          'Gallery/Pictures/${settings.downloadFolder} \u00b7 cache \u00b7 reset',
                      onTap: () => _openPage(
                        _DataSettingsPage(
                          session: session,
                          onOpenProfile: _openProfile,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.info_outline_rounded,
                      title: 'About',
                      subtitle: 'remmy 1.1.0',
                      onTap: () => _openPage(
                        _AboutSettingsPage(
                          session: session,
                          onOpenProfile: _openProfile,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text(
                  'remmy is an independent client. Content comes from the '
                  'Lemmy instance you choose. Instance rules and moderation '
                  'apply.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.colors.textFaint,
                    fontSize: 10,
                    height: 1.5,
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

Future<void> _editDownloadFolder(
    BuildContext context, SettingsController settings) async {
  final controller = TextEditingController(text: settings.downloadFolder);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Download folder'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Media downloads save to the public gallery in this folder: '
            'Pictures/<folder> for images and Movies/<folder> for videos, '
            'where your gallery apps can find them.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Folder name',
              hintText: 'remmy',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (result != null) await settings.setDownloadFolder(result);
}

Future<void> _editGatewayUrl(
    BuildContext context, SettingsController settings) async {
  final controller = TextEditingController(text: settings.gatewayUrl);
  final result = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Push gateway'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Optional server that polls your Lemmy account and pushes to '
            'your UnifiedPush endpoint. Leave empty to rely on local '
            'background polling only.',
            style: TextStyle(fontSize: 12, height: 1.45),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: 'Gateway URL',
              hintText: 'https://push.example.com',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, controller.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  controller.dispose();
  if (result != null) await settings.setGatewayUrl(result);
}

Future<void> _pickTheme(
    BuildContext context, SettingsController settings) async {
  final selected = await showModalBottomSheet<RemmyThemeId>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.colors.surface,
    builder: (context) =>
        _ThemeSheet(current: settings.themeId, settings: settings),
  );
  if (selected != null) await settings.setTheme(selected);
}

Future<void> _pickAccent(
    BuildContext context, SettingsController settings) async {
  final selected = await showModalBottomSheet<RemmyAccent>(
    context: context,
    backgroundColor: context.colors.surface,
    builder: (context) => _AccentSheet(current: settings.accent),
  );
  if (selected != null) await settings.setAccent(selected);
}

Future<void> _pickNsfw(BuildContext context, SettingsController settings) {
  return _pickOption<NsfwMode>(
    context,
    title: 'Sensitive content',
    values: NsfwMode.values,
    selected: settings.nsfwMode,
    label: (value) => value.label,
    subtitle: (value) => value.description,
    onSelected: settings.setNsfwMode,
  );
}

Future<void> _pickFeedImages(
    BuildContext context, SettingsController settings) {
  return _pickOption<FeedImageMode>(
    context,
    title: 'Load feed images',
    values: FeedImageMode.values,
    selected: settings.feedImageMode,
    label: (value) => value.label,
    subtitle: (value) => value.description,
    onSelected: settings.setFeedImageMode,
  );
}

Future<void> _pickListing(BuildContext context, SettingsController settings) {
  return _pickOption<PostListingType>(
    context,
    title: 'Default listing',
    values: PostListingType.values,
    selected: settings.defaultListing,
    label: (value) => value.label,
    onSelected: settings.setDefaultListing,
  );
}

Future<void> _pickPostSort(BuildContext context, SettingsController settings) {
  return _pickOption<PostSortType>(
    context,
    title: 'Default post sorting',
    values: PostSortType.values,
    selected: settings.defaultPostSort,
    label: (value) => value.label,
    onSelected: settings.setDefaultPostSort,
  );
}

Future<void> _pickCommentSort(
    BuildContext context, SettingsController settings) {
  return _pickOption<CommentSortType>(
    context,
    title: 'Default comment sorting',
    values: CommentSortType.values,
    selected: settings.defaultCommentSort,
    label: (value) => value.label,
    onSelected: settings.setDefaultCommentSort,
  );
}

Future<void> _pickOption<T>(
  BuildContext context, {
  required String title,
  required List<T> values,
  required T selected,
  required String Function(T) label,
  required Future<void> Function(T) onSelected,
  String Function(T)? subtitle,
}) async {
  final choice = await showModalBottomSheet<T>(
    context: context,
    backgroundColor: context.colors.surface,
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final value in values)
                  ListTile(
                    title: Text(
                      label(value),
                      style: const TextStyle(fontSize: 14),
                    ),
                    subtitle: subtitle == null
                        ? null
                        : Text(
                            subtitle(value),
                            style: TextStyle(
                              color: context.colors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                    trailing: value == selected
                        ? Icon(
                            Icons.check_rounded,
                            color: context.colors.accent,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, value),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
  if (choice != null) await onSelected(choice);
}

Future<void> _clearCaches(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  context.read<LemmyRepository>().clearCache();
  try {
    await DefaultCacheManager().emptyCache();
  } on Object {
    // Disk cache clearing is best effort.
  }
  PaintingBinding.instance.imageCache
    ..clear()
    ..clearLiveImages();
  messenger.showSnackBar(
    const SnackBar(content: Text('Cached data cleared')),
  );
}

Future<void> _resetSettings(
    BuildContext context, SettingsController settings) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Reset settings?'),
      content: const Text(
        'Theme, text size, feed defaults and content preferences will be '
        'restored to their defaults. Your account and instance are kept.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Reset'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  await settings.reset();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Settings reset')),
  );
}

void _showPrivacy(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Privacy'),
      content: const Text(
        'Your session token is stored with flutter_secure_storage, backed by '
        'the Android Keystore. Your password is used once to sign in and is '
        'never written to disk. The app has no analytics, telemetry or ad '
        'SDKs, and never loads images embedded in markdown automatically.\n\n'
        'Network requests go only to the HTTPS instance you selected.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

void _showAbout(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('About remmy'),
      content: const Text(
        'remmy is a native Android client for Lemmy, the federated link '
        'aggregator and discussion platform.\n\n'
        'Built with Flutter and the Lemmy v3 API. It supports browsing, '
        'searching, voting, commenting, posting, following communities, '
        'saved posts, private messages and an inbox for replies and '
        'mentions.\n\n'
        'Sensitive content is hidden by default; you can choose to blur or '
        'show it in Settings. No tracking or telemetry.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

Future<void> _openInstanceSite(
    BuildContext context, SessionController session) async {
  final url = session.instanceUrl;
  if (url == null) return;
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  final messenger = ScaffoldMessenger.of(context);
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not open the instance website.')),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        title.toUpperCase(),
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

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.colors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.trailing,
    this.destructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final titleColor =
        destructive ? const Color(0xFFFF8A8A) : context.colors.textPrimary;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: destructive
                    ? const Color(0xFFFF8A8A)
                    : context.colors.textSecondary,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: context.colors.textMuted,
                        fontSize: 10.5,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 10),
                trailing!,
              ] else if (onTap != null) ...[
                const SizedBox(width: 10),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: context.colors.textFaint,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _StaticBadge extends StatelessWidget {
  const _StaticBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: context.colors.surfaceRaised,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: context.colors.border),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: context.colors.textMuted,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SwitchInstanceDialog extends StatefulWidget {
  const _SwitchInstanceDialog({required this.session});

  final SessionController session;

  @override
  State<_SwitchInstanceDialog> createState() => _SwitchInstanceDialogState();
}

class _SwitchInstanceDialogState extends State<_SwitchInstanceDialog> {
  late final TextEditingController _controller;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.session.instanceUrl ?? '');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _switch() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final normalized = InstanceUrl.normalize(_controller.text);
      if (normalized == widget.session.instanceUrl) {
        Navigator.pop(context, true);
        return;
      }
      await widget.session.switchInstance(normalized);
      if (!mounted) return;
      Navigator.pop(context, true);
    } on FormatException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.message;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ApiException.friendly(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Switch instance'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Changing instance signs you out. Your account and saved token '
            'stay tied to the current instance.',
            style: TextStyle(
              color: context.colors.textSecondary,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            enabled: !_loading,
            keyboardType: TextInputType.url,
            autocorrect: false,
            onSubmitted: (_) => _switch(),
            decoration: const InputDecoration(
              labelText: 'Instance address',
              hintText: 'https://lemmy.world',
              prefixIcon: Icon(Icons.public_rounded, size: 19),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final instance in recommendedInstances.take(3))
                ActionChip(
                  label: Text(
                    instance.name,
                    style: const TextStyle(fontSize: 10),
                  ),
                  onPressed: _loading
                      ? null
                      : () => setState(() {
                            _controller.text = instance.url;
                          }),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(
                color: Color(0xFFFF9B9B),
                fontSize: 11.5,
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _loading ? null : _switch,
          child: _loading
              ? const SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Switch'),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: context.colors.textSecondary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: context.colors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: context.colors.textMuted,
                    fontSize: 10.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.slider,
  });

  final IconData icon;
  final String title;
  final String value;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: context.colors.textSecondary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: context.colors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  color: context.colors.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          slider,
        ],
      ),
    );
  }
}

class _ThemeSwatch extends StatelessWidget {
  const _ThemeSwatch({required this.colors});

  final RemmyColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 24,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: colors.borderStrong),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: colors.accent,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _ThemeSheet extends StatelessWidget {
  const _ThemeSheet({required this.current, required this.settings});

  final RemmyThemeId current;
  final SettingsController settings;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Choose a theme',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const _SheetGroupLabel('Remmy themes'),
                for (final theme in RemmyThemeId.values.where(
                  (t) =>
                      t != RemmyThemeId.materialLight &&
                      t != RemmyThemeId.materialDark &&
                      t != RemmyThemeId.dynamicSystem,
                ))
                  _ThemeOption(
                    theme: theme,
                    colors: settings.previewColors(theme),
                    selected: theme == current,
                    onTap: () => Navigator.pop(context, theme),
                  ),
                const _SheetGroupLabel('Material 3'),
                for (final theme in [
                  RemmyThemeId.materialLight,
                  RemmyThemeId.materialDark,
                  RemmyThemeId.dynamicSystem,
                ])
                  _ThemeOption(
                    theme: theme,
                    colors: settings.previewColors(theme),
                    selected: theme == current,
                    onTap: () => Navigator.pop(context, theme),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetGroupLabel extends StatelessWidget {
  const _SheetGroupLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 10),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: context.colors.textFaint,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.theme,
    required this.colors,
    required this.selected,
    required this.onTap,
  });

  final RemmyThemeId theme;
  final RemmyColors colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? palette.accent : palette.border,
                width: selected ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 44,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: palette.background,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 5,
                        width: 32,
                        decoration: BoxDecoration(
                          color: palette.accent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: 5,
                        width: 44,
                        decoration: BoxDecoration(
                          color: palette.textSecondary,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: 5,
                        width: 26,
                        decoration: BoxDecoration(
                          color: palette.surfaceRaised,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        theme.label,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        theme.description,
                        style: TextStyle(
                          color: palette.textMuted,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: palette.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccentSheet extends StatelessWidget {
  const _AccentSheet({required this.current});

  final RemmyAccent current;

  @override
  Widget build(BuildContext context) {
    final palette = context.colors;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Accent color',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 14,
              children: [
                for (final accent in RemmyAccent.values)
                  InkWell(
                    onTap: () => Navigator.pop(context, accent),
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 64,
                      child: Column(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: accent.color ?? palette.accent,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent == current
                                    ? palette.textPrimary
                                    : palette.borderStrong,
                                width: accent == current ? 2 : 1,
                              ),
                            ),
                            child: accent == current
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 20,
                                    color: (accent.color ?? palette.accent)
                                                .computeLuminance() >
                                            0.55
                                        ? Colors.black
                                        : Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            accent.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: palette.textMuted,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceSettingsPage extends StatelessWidget {
  const _AppearanceSettingsPage(
      {required this.session, required this.onOpenProfile});

  final SessionController session;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return Scaffold(
      appBar: DetailAppBar(
        title: 'Appearance',
        session: session,
        onProfile: onOpenProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.palette_outlined,
                      title: 'Theme',
                      subtitle:
                          '${settings.themeId.label} · ${settings.themeId.description}',
                      trailing: _ThemeSwatch(colors: settings.colors),
                      onTap: () => _pickTheme(context, settings),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.color_lens_outlined,
                      title: 'Accent color',
                      subtitle: settings.accent == RemmyAccent.themeDefault
                          ? 'Uses the theme accent'
                          : settings.accent.label,
                      trailing: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: settings.colors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: settings.colors.borderStrong,
                          ),
                        ),
                      ),
                      onTap: () => _pickAccent(context, settings),
                    ),
                    const Divider(height: 1),
                    _SliderRow(
                      icon: Icons.format_size_rounded,
                      title: 'Text size',
                      value: '${(settings.fontScale * 100).round()}%',
                      slider: Slider(
                        value: settings.fontScale,
                        min: 0.85,
                        max: 1.35,
                        divisions: 10,
                        onChanged: settings.setFontScale,
                      ),
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.view_agenda_outlined,
                      title: 'Compact cards',
                      subtitle: 'Show shorter previews in feeds',
                      value: settings.compactCards,
                      onChanged: settings.setCompactCards,
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.history_rounded,
                      title: 'Remember last tab',
                      subtitle: 'Reopen the tab you used last',
                      value: settings.rememberTab,
                      onChanged: settings.setRememberTab,
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.vibration_rounded,
                      title: 'Haptic feedback',
                      subtitle: 'Vibrate briefly on vote and save',
                      value: settings.haptics,
                      onChanged: settings.setHaptics,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedSettingsPage extends StatelessWidget {
  const _FeedSettingsPage({required this.session, required this.onOpenProfile});

  final SessionController session;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return Scaffold(
      appBar: DetailAppBar(
        title: 'Feed & content',
        session: session,
        onProfile: onOpenProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.dynamic_feed_outlined,
                      title: 'Default listing',
                      subtitle: 'Feed shown when Home opens',
                      trailing:
                          _StaticBadge(label: settings.defaultListing.label),
                      onTap: () => _pickListing(context, settings),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.sort_rounded,
                      title: 'Post sorting',
                      subtitle: 'Default sort for feeds',
                      trailing:
                          _StaticBadge(label: settings.defaultPostSort.label),
                      onTap: () => _pickPostSort(context, settings),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.forum_outlined,
                      title: 'Comment sorting',
                      subtitle: 'Default sort for discussions',
                      trailing: _StaticBadge(
                          label: settings.defaultCommentSort.label),
                      onTap: () => _pickCommentSort(context, settings),
                    ),
                  ],
                ),
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.visibility_outlined,
                      title: 'Sensitive content',
                      subtitle: settings.nsfwMode.description,
                      trailing: _StaticBadge(label: settings.nsfwMode.label),
                      onTap: () => _pickNsfw(context, settings),
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.blur_on_rounded,
                      title: 'Blur images',
                      subtitle: 'Blur post media until you tap it',
                      value: settings.blurMedia,
                      onChanged: settings.setBlurMedia,
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.image_outlined,
                      title: 'Load feed images',
                      subtitle: settings.feedImageMode.description,
                      trailing:
                          _StaticBadge(label: settings.feedImageMode.label),
                      onTap: () => _pickFeedImages(context, settings),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.aspect_ratio_rounded,
                      title: 'Post image height',
                      subtitle: settings.imageHeightMode.description,
                      trailing:
                          _StaticBadge(label: settings.imageHeightMode.label),
                      onTap: () => _pickOption<PostImageHeight>(
                        context,
                        title: 'Post image height',
                        values: PostImageHeight.values,
                        selected: settings.imageHeightMode,
                        label: (v) => v.label,
                        subtitle: (v) => v.description,
                        onSelected: settings.setImageHeightMode,
                      ),
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.code_rounded,
                      title: 'Inline markdown images',
                      subtitle: 'Load images written in post and comment text',
                      value: settings.inlineMarkdownImages,
                      onChanged: settings.setInlineMarkdownImages,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GesturesSettingsPage extends StatelessWidget {
  const _GesturesSettingsPage(
      {required this.session, required this.onOpenProfile});

  final SessionController session;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return Scaffold(
      appBar: DetailAppBar(
        title: 'Gestures',
        session: session,
        onProfile: onOpenProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _Card(
                  children: [
                    _SwitchRow(
                      icon: Icons.swipe_rounded,
                      title: 'Swipe actions',
                      subtitle: 'Swipe posts and comments for quick actions',
                      value: settings.swipeEnabled,
                      onChanged: settings.setSwipeEnabled,
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.arrow_forward_rounded,
                      title: 'Swipe right on posts',
                      subtitle: 'Action when swiping a post right',
                      trailing:
                          _StaticBadge(label: settings.postSwipeRight.label),
                      onTap: () => _pickOption<SwipeAction>(
                        context,
                        title: 'Swipe right on posts',
                        values: SwipeAction.values,
                        selected: settings.postSwipeRight,
                        label: (v) => v.label,
                        onSelected: settings.setPostSwipeRight,
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.arrow_back_rounded,
                      title: 'Swipe left on posts',
                      subtitle: 'Action when swiping a post left',
                      trailing:
                          _StaticBadge(label: settings.postSwipeLeft.label),
                      onTap: () => _pickOption<SwipeAction>(
                        context,
                        title: 'Swipe left on posts',
                        values: SwipeAction.values,
                        selected: settings.postSwipeLeft,
                        label: (v) => v.label,
                        onSelected: settings.setPostSwipeLeft,
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.arrow_forward_rounded,
                      title: 'Long swipe right',
                      subtitle:
                          'Action past the heavy threshold, swiping right',
                      trailing: _StaticBadge(
                        label: settings.postSwipeRightHeavy.label,
                      ),
                      onTap: () => _pickOption<SwipeAction>(
                        context,
                        title: 'Long swipe right on posts',
                        values: SwipeAction.values,
                        selected: settings.postSwipeRightHeavy,
                        label: (v) => v.label,
                        onSelected: settings.setPostSwipeRightHeavy,
                      ),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.arrow_back_rounded,
                      title: 'Long swipe left',
                      subtitle: 'Action past the heavy threshold, swiping left',
                      trailing: _StaticBadge(
                        label: settings.postSwipeLeftHeavy.label,
                      ),
                      onTap: () => _pickOption<SwipeAction>(
                        context,
                        title: 'Long swipe left on posts',
                        values: SwipeAction.values,
                        selected: settings.postSwipeLeftHeavy,
                        label: (v) => v.label,
                        onSelected: settings.setPostSwipeLeftHeavy,
                      ),
                    ),
                    const Divider(height: 1),
                    _SliderRow(
                      icon: Icons.touch_app_rounded,
                      title: 'Light swipe distance',
                      value: '${settings.swipeLightPercent}%',
                      slider: Slider(
                        value: settings.swipeLightPercent.toDouble(),
                        min: 10,
                        max: 40,
                        divisions: 6,
                        onChanged: (v) =>
                            settings.setSwipeLightPercent(v.round()),
                      ),
                    ),
                    _SliderRow(
                      icon: Icons.gesture_rounded,
                      title: 'Heavy swipe distance',
                      value: '${settings.swipeHeavyPercent}%',
                      slider: Slider(
                        value: settings.swipeHeavyPercent.toDouble(),
                        min: 35,
                        max: 80,
                        divisions: 9,
                        onChanged: (v) =>
                            settings.setSwipeHeavyPercent(v.round()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NotificationsSettingsPage extends StatelessWidget {
  const _NotificationsSettingsPage(
      {required this.session, required this.onOpenProfile});

  final SessionController session;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final notifications = context.watch<NotificationController>();
    return Scaffold(
      appBar: DetailAppBar(
        title: 'Notifications',
        session: session,
        onProfile: onOpenProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _Card(
                  children: [
                    _SwitchRow(
                      icon: Icons.notifications_active_outlined,
                      title: 'Notifications',
                      subtitle: 'Notify about replies, mentions and messages',
                      value: settings.notificationsEnabled,
                      onChanged: (value) =>
                          notifications.setNotificationsEnabled(value),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.schedule_rounded,
                      title: 'Background check interval',
                      subtitle: 'How often remmy checks for new activity',
                      trailing: _StaticBadge(
                        label: settings.pollMinutes == 0
                            ? 'Off'
                            : 'Every ${settings.pollMinutes} min',
                      ),
                      onTap: () => _pickOption<int>(
                        context,
                        title: 'Background check interval',
                        values: const [0, 15, 30, 60],
                        selected: settings.pollMinutes,
                        label: (v) => v == 0 ? 'Off' : 'Every $v minutes',
                        subtitle: (v) => v == 0
                            ? 'Only check while the app is open'
                            : 'Android minimum is 15 minutes',
                        onSelected: settings.setPollMinutes,
                      ),
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.reply_rounded,
                      title: 'Replies',
                      subtitle: 'Someone replied to your comment',
                      value: settings.notifyReplies,
                      onChanged: settings.setNotifyReplies,
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.alternate_email_rounded,
                      title: 'Mentions',
                      subtitle: 'Someone mentioned you',
                      value: settings.notifyMentions,
                      onChanged: settings.setNotifyMentions,
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.forum_outlined,
                      title: 'Private messages',
                      subtitle: 'New chat messages',
                      value: settings.notifyMessages,
                      onChanged: settings.setNotifyMessages,
                    ),
                    const Divider(height: 1),
                    _SwitchRow(
                      icon: Icons.push_pin_outlined,
                      title: 'UnifiedPush',
                      subtitle: notifications.hasEndpoint
                          ? 'Registered${notifications.distributor == null ? '' : ' via ${notifications.distributor}'}'
                          : notifications.status,
                      value: settings.unifiedPushEnabled,
                      onChanged: (value) =>
                          notifications.setUnifiedPushEnabled(value),
                    ),
                    if (notifications.hasEndpoint) ...[
                      const Divider(height: 1),
                      _SettingRow(
                        icon: Icons.link_rounded,
                        title: 'Push endpoint',
                        subtitle: notifications.endpoint!,
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: notifications.endpoint!),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Endpoint copied')),
                          );
                        },
                      ),
                    ],
                    if (settings.unifiedPushEnabled &&
                        !notifications.hasEndpoint) ...[
                      const Divider(height: 1),
                      _SettingRow(
                        icon: Icons.how_to_reg_rounded,
                        title: notifications.busy
                            ? 'Registering…'
                            : 'Register with distributor',
                        subtitle: notifications.distributor == null
                            ? 'No distributor selected yet'
                            : 'Via ${notifications.distributor}',
                        onTap: notifications.busy
                            ? null
                            : () => notifications.registerUnifiedPush(),
                      ),
                    ],
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.public_rounded,
                      title: 'Push gateway',
                      subtitle: settings.gatewayUrl.isEmpty
                          ? 'Optional self-hosted gateway URL'
                          : settings.gatewayUrl,
                      onTap: () => _editGatewayUrl(context, settings),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.notifications_outlined,
                      title: 'Send test notification',
                      subtitle: 'Verify notifications are working',
                      onTap: () => notifications.testNotification(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DataSettingsPage extends StatelessWidget {
  const _DataSettingsPage({required this.session, required this.onOpenProfile});

  final SessionController session;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return Scaffold(
      appBar: DetailAppBar(
        title: 'Data & privacy',
        session: session,
        onProfile: onOpenProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.folder_outlined,
                      title: 'Download folder',
                      subtitle:
                          'Gallery/Pictures/${settings.downloadFolder} (images), '
                          'Movies/${settings.downloadFolder} (videos)',
                      trailing: _StaticBadge(label: settings.downloadFolder),
                      onTap: () => _editDownloadFolder(context, settings),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.cleaning_services_outlined,
                      title: 'Clear cached data',
                      subtitle: 'Community lists plus downloaded images',
                      onTap: () => _clearCaches(context),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.restart_alt_rounded,
                      title: 'Reset settings',
                      subtitle: 'Restore every appearance and content default',
                      onTap: () => _resetSettings(context, settings),
                    ),
                  ],
                ),
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.shield_outlined,
                      title: 'Session storage',
                      subtitle:
                          'Android Keystore-backed secure storage; passwords are never saved',
                      onTap: () => _showPrivacy(context),
                    ),
                    const Divider(height: 1),
                    const _SettingRow(
                      icon: Icons.block_outlined,
                      title: 'Tracking',
                      subtitle: 'No analytics, telemetry or ad SDKs',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AboutSettingsPage extends StatelessWidget {
  const _AboutSettingsPage(
      {required this.session, required this.onOpenProfile});

  final SessionController session;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DetailAppBar(
        title: 'About',
        session: session,
        onProfile: onOpenProfile,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              children: [
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.info_outline_rounded,
                      title: 'remmy',
                      subtitle: 'A native Lemmy client for Android',
                      trailing: const _StaticBadge(label: '1.1.0'),
                      onTap: () => _showAbout(context),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.code_rounded,
                      title: 'API',
                      subtitle: 'Lemmy v3 REST API',
                      onTap: () => _showAbout(context),
                    ),
                    const Divider(height: 1),
                    _SettingRow(
                      icon: Icons.open_in_new_rounded,
                      title: 'Open instance website',
                      subtitle: session.instanceUrl ?? 'No instance connected',
                      onTap: session.instanceUrl == null
                          ? null
                          : () => _openInstanceSite(context, session),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
