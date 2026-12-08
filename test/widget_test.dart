import 'package:flutter_test/flutter_test.dart';
import 'package:lemmit/core/theme/app_theme.dart';
import 'package:lemmit/core/theme/lemmit_colors.dart';
import 'package:lemmit/widgets/sensitive_reveal.dart';
import 'package:lemmit/widgets/state_views.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders an empty state inside a themed app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(LemmitColors.base(LemmitThemeId.ember)),
        home: const Scaffold(
          body: EmptyView(
            icon: Icons.forum_outlined,
            title: 'Nothing here yet',
            message: 'Try another listing.',
          ),
        ),
      ),
    );

    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('Try another listing.'), findsOneWidget);
  });

  testWidgets('sensitive reveal blurs then reveals on tap', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(LemmitColors.base(LemmitThemeId.ember)),
        home: const Scaffold(
          body: SensitiveReveal(
            child: SizedBox(height: 220, child: Text('secret post')),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Sensitive content'), findsOneWidget);
    expect(find.text('Tap to reveal'), findsOneWidget);

    await tester.tap(find.byType(SensitiveReveal));
    await tester.pump();

    expect(find.text('Sensitive content'), findsNothing);
    expect(find.text('secret post'), findsOneWidget);
  });
}
