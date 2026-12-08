import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/api/api_exception.dart';
import '../../core/config/instances.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/instance_url.dart';
import '../../core/utils/relative_time.dart';
import '../../widgets/avatars.dart';
import '../auth/login_screen.dart';
import '../profile/profile_screen.dart';
import '../shell/lemmit_app_bar.dart';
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

  Future<void> _openInstanceSite() async {
    final session = context.read<SessionController>();
    final url = session.instanceUrl;
    if (url == null) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the instance website.')),
      );
    }
  }

  void _openProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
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
                                    color: AppColors.surfaceRaised,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.borderStrong,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.person_outline_rounded,
                                    color: AppColors.textMuted,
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
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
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
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (user == null)
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 19,
                                  color: AppColors.textFaint,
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
                              style: const TextStyle(
                                color: AppColors.textFaint,
                                fontSize: 10,
                              ),
                            ),
                      onTap: _openInstanceSite,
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
                const SizedBox(height: 22),
                const _SectionTitle('Content & privacy'),
                _Card(
                  children: [
                    const _SettingRow(
                      icon: Icons.visibility_off_outlined,
                      title: 'NSFW content',
                      subtitle: 'Always hidden in lemmit',
                      trailing: _StaticBadge(label: 'Hidden'),
                    ),
                    const Divider(height: 1),
                    const _SettingRow(
                      icon: Icons.palette_outlined,
                      title: 'Appearance',
                      subtitle: 'Dark theme tuned for OLED screens',
                      trailing: _StaticBadge(label: 'Dark'),
                    ),
                    const Divider(height: 1),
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
                const SizedBox(height: 22),
                const _SectionTitle('About'),
                _Card(
                  children: [
                    _SettingRow(
                      icon: Icons.info_outline_rounded,
                      title: 'lemmit',
                      subtitle: 'A native Lemmy client for Android',
                      trailing: const _StaticBadge(label: '1.0.0'),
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
                          : _openInstanceSite,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'lemmit is an independent client. Content comes from the '
                  'Lemmy instance you choose. Instance rules and moderation '
                  'apply.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textFaint,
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
        title: const Text('About lemmit'),
        content: const Text(
          'lemmit is a native Android client for Lemmy, the federated link '
          'aggregator and discussion platform.\n\n'
          'Built with Flutter and the Lemmy v3 API. It supports browsing, '
          'searching, voting, commenting, posting, following communities, '
          'saved posts, private messages and an inbox for replies and '
          'mentions.\n\n'
          'NSFW content is hidden by design. No tracking or telemetry.',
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
        style: const TextStyle(
          color: AppColors.textFaint,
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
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
        destructive ? const Color(0xFFFF8A8A) : AppColors.textPrimary;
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
                    : AppColors.textSecondary,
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
                      style: const TextStyle(
                        color: AppColors.textMuted,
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
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: AppColors.textFaint,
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
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.textMuted,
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
          const Text(
            'Changing instance signs you out. Your account and saved token '
            'stay tied to the current instance.',
            style: TextStyle(
              color: AppColors.textSecondary,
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
