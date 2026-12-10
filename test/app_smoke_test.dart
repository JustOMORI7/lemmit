import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/app.dart';
import 'package:remmy/core/settings/settings_controller.dart';
import 'package:remmy/core/theme/remmy_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app boots into instance setup and swaps themes', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsController();
    await settings.load();

    await tester.pumpWidget(RemmyApp(settings: settings));
    // Let session bootstrap finish (secure storage is unavailable in tests and
    // is handled gracefully).
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(RemmyApp), findsOneWidget);

    final before = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!;
    expect(before.brightness, Brightness.dark);

    await settings.setTheme(RemmyThemeId.paper);
    await tester.pump();

    final after = tester.widget<MaterialApp>(find.byType(MaterialApp)).theme!;
    expect(after.brightness, Brightness.light);
    final palette = after.extension<RemmyColors>();
    expect(palette, isNotNull);
    expect(palette!.id, RemmyThemeId.paper);
  });
}
