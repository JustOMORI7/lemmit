import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/l10n/app_localizations.dart';
import 'package:remmy/core/theme/app_theme.dart';
import 'package:remmy/core/theme/remmy_colors.dart';
import 'package:remmy/widgets/sensitive_reveal.dart';
import 'package:remmy/widgets/state_views.dart';
import 'package:remmy/widgets/swipe_actions.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('renders an empty state inside a themed app', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.build(RemmyColors.base(RemmyThemeId.ember)),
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
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.build(RemmyColors.base(RemmyThemeId.ember)),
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
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.build(RemmyColors.base(RemmyThemeId.ember)),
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

  testWidgets('long swipe triggers the heavy action', (tester) async {
    var light = 0;
    var heavy = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.build(RemmyColors.base(RemmyThemeId.ember)),
        home: Scaffold(
          body: SwipeActions(
            startToEnd: SwipeActionSpec(
              icon: Icons.arrow_upward_rounded,
              label: 'Upvote',
              onTrigger: () => light += 1,
            ),
            startToEndHeavy: SwipeActionSpec(
              icon: Icons.arrow_downward_rounded,
              label: 'Downvote',
              onTrigger: () => heavy += 1,
            ),
            child: const SizedBox(
              height: 80,
              width: 400,
              child: Text('card body two'),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.text('card body two'), const Offset(520, 0));
    await tester.pumpAndSettle();

    expect(light, 0);
    expect(heavy, 1);
  });
}
