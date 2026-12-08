import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../shell/session_controller.dart';
import 'login_screen.dart';

/// Shows a sign-in sheet when an authenticated action is requested.
/// Returns true if the user is signed in after the interaction.
Future<bool> requireAuthentication(
  BuildContext context,
  SessionController session, {
  required String action,
}) async {
  if (session.isAuthenticated) return true;

  final shouldSignIn = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              color: context.colors.accent,
              size: 30,
            ),
            const SizedBox(height: 12),
            Text(
              'Sign in to $action',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'You can keep browsing ${session.instanceHost} anonymously, but this action needs an account.',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                    color: context.colors.textMuted,
                  ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, true),
              child: const Text('Sign in'),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.pop(sheetContext, false),
              child: const Text('Not now'),
            ),
          ],
        ),
      ),
    ),
  );

  if (shouldSignIn != true || !context.mounted) return false;

  final result = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider<SessionController>.value(
        value: session,
        child: const LoginScreen(),
      ),
    ),
  );
  return result == true && session.isAuthenticated;
}
