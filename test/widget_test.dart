import 'package:flutter_test/flutter_test.dart';
import 'package:lemmit/core/theme/app_theme.dart';
import 'package:lemmit/core/theme/lemmit_colors.dart';
import 'package:lemmit/widgets/sensitive_reveal.dart';
import 'package:lemmit/widgets/state_views.dart';
import 'package:lemmit/widgets/swipe_actions.dart';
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

  testWidgets('swipe right triggers the bound action', (tester) async {
    var triggered = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(LemmitColors.base(LemmitThemeId.ember)),
        home: Scaffold(
          body: SwipeActions(
            startToEnd: SwipeActionSpec(
              icon: Icons.arrow_upward_rounded,
              label: 'Upvote',
              onTrigger: () => triggered += 1,
            ),
            child: const SizedBox(
              height: 80,
              width: 400,
              child: Text('card body'),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.text('card body'), const Offset(320, 0));
    await tester.pumpAndSettle();

    expect(triggered, 1);
  });
}
