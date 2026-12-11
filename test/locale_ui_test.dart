import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remmy/app.dart';
import 'package:remmy/core/settings/settings_controller.dart';
import 'package:remmy/features/chat/chat_screen.dart';
import 'package:remmy/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'e2e/fake_lemmy_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Changing locale to Turkish + Settings sliders + Chat',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'instance_url': 'https://lemmy.test',
      'onboarding_complete': true,
      'locale_code': '',
    });
    final settings = SettingsController();
    await settings.load();
    final server = FakeLemmyServer();
    final tokenStore = InMemoryTokenStore('test-jwt-token');

    await tester.pumpWidget(
      RemmyApp(
        settings: settings,
        httpClient: server.createClient(),
        tokenStore: tokenStore,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Open SettingsScreen via Navigator from Home
    final nav = Navigator.of(tester.element(find.byType(Scaffold).last));
    nav.push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    await tester.pumpAndSettle();

    // Change locale to Turkish
    await settings.setLocaleCode('tr');
    await tester.pumpAndSettle();

    // Open Appearance sub-screen
    await tester.tap(find.byIcon(Icons.palette_outlined).first);
    await tester.pumpAndSettle();

    // Drag the first slider (fontScale)
    final sliders = find.byType(Slider);
    expect(sliders, findsWidgets);
    await tester.drag(sliders.first, const Offset(30, 0));
    await tester.pumpAndSettle();

    // Also test ChatScreen and ConversationScreen in Turkish locale
    nav.push(MaterialPageRoute(builder: (_) => const ChatScreen()));
    await tester.pumpAndSettle();
    final aliceFinder = find.textContaining('alice');
    if (aliceFinder.evaluate().isNotEmpty) {
      await tester.tap(aliceFinder.first);
      await tester.pumpAndSettle();
    }
  });
}
