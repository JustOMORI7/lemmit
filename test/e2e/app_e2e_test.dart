import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:remmy/app.dart';
import 'package:remmy/core/settings/settings_controller.dart';
import 'package:remmy/data/repositories/lemmy_repository.dart';
import 'package:remmy/features/chat/conversation_screen.dart';
import 'package:remmy/features/post/post_detail_screen.dart';
import 'package:remmy/features/profile/user_profile_screen.dart';
import 'package:remmy/widgets/avatars.dart';
import 'package:remmy/widgets/video_player_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_lemmy_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<({FakeLemmyServer server, SettingsController settings})> bootApp(
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'instance_url': 'https://lemmy.test',
      'onboarding_complete': true,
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
    await tester.pumpAndSettle(const Duration(seconds: 2));
    return (server: server, settings: settings);
  }

  testWidgets('E2E 1: Pictrs image upload uses /pictrs/image, images[], and Cookie jwt',
      (tester) async {
    final env = await bootApp(tester);
    final repo = tester
        .element(find.byType(Scaffold).first)
        .read<LemmyRepository>();

    final uploadedUrl = await repo.uploadImage(
      bytes: Uint8List.fromList([137, 80, 78, 71]),
      filename: 'test.png',
    );

    expect(uploadedUrl, 'https://lemmy.test/pictrs/image/uploaded123.png');
    expect(env.server.lastPictrsField, 'images[]');
    expect(env.server.lastPictrsCookie, 'jwt=test-jwt-token');
    expect(env.server.lastPictrsAuth, 'Bearer test-jwt-token');
  });

  testWidgets('E2E 2: Video posts (embed_video_url & direct mp4) render in feed and open VideoPlayerView',
      (tester) async {
    await bootApp(tester);

    // Both video posts should be visible in the Home feed with play badges.
    expect(find.text('Embedded Video Post Without Thumbnail'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsAtLeastNWidgets(1));

    await tester.scrollUntilVisible(
      find.text('Direct MP4 Video Post'),
      300,
    );
    expect(find.text('Direct MP4 Video Post'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsAtLeastNWidgets(1));

    await tester.scrollUntilVisible(
      find.text('Embedded Video Post Without Thumbnail'),
      -300,
    );

    await tester.ensureVisible(
      find.text('Embedded Video Post Without Thumbnail'),
    );
    await tester.pumpAndSettle();

    // Open the embedded video post and verify VideoPlayerView uses embed_video_url.
    await tester.tap(find.text('Embedded Video Post Without Thumbnail'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(PostDetailScreen), findsOneWidget);
    final playerFinder = find.byType(VideoPlayerView);
    expect(playerFinder, findsOneWidget);
    final player = tester.widget<VideoPlayerView>(playerFinder);
    expect(player.url, 'https://peertube.test/videos/abc.mp4');
  });

  testWidgets('E2E 3: Inbox reply opens PostDetailScreen directly at target comment',
      (tester) async {
    await bootApp(tester);

    // Switch to Inbox tab.
    await tester.tap(find.byIcon(Icons.inbox_outlined));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(
      find.textContaining('TARGET_REPLY_COMMENT_25'),
      findsOneWidget,
    );

    // Tap the reply notification.
    await tester.tap(find.textContaining('TARGET_REPLY_COMMENT_25'));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.byType(PostDetailScreen), findsOneWidget);
    // Target comment #25 must be scrolled into view and visible without manual scrolling!
    expect(
      find.textContaining('TARGET_REPLY_COMMENT_25'),
      findsOneWidget,
    );
  });

  testWidgets(
      'E2E 4: Chat profile navigation, auto-polling without refresh button, swipe-to-reply, edit/delete',
      (tester) async {
    final env = await bootApp(tester);

    // Switch to Chat tab.
    await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Alice'), findsOneWidget);

    // 4a. Tap friend's avatar in chat list -> opens UserProfileScreen.
    final chatTileAvatar = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(UserAvatar),
    );
    expect(chatTileAvatar, findsOneWidget);
    await tester.tap(chatTileAvatar);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(UserProfileScreen), findsOneWidget);

    // Navigate back to Chat list.
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 4b. Open conversation with Alice.
    await tester.tap(find.text('Alice'));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(ConversationScreen), findsOneWidget);
    expect(find.text('Selam! Nasılsın?'), findsOneWidget);

    // 4c. Tap Alice in ConversationScreen AppBar -> opens UserProfileScreen.
    await tester.tap(find.text('@alice'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.byType(UserProfileScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 4d. Real-time auto-polling: inject incoming message and advance 5s.
    env.server.injectIncomingMessageFromAlice('Anlık mesaj geldi!');
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Anlık mesaj geldi!'), findsOneWidget);

    // 4e. Swipe-to-reply on Alice's message.
    await tester.drag(
      find.text('Anlık mesaj geldi!'),
      const Offset(120, 0),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Alice'), findsAtLeastNWidgets(1));
    await tester.enterText(
      find.byType(TextField),
      'Evet anında gördüm!',
    );
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(
      env.server.lastSentPmBody?['content'],
      '> **@alice**: Anlık mesaj geldi!\n\nEvet anında gördüm!',
    );
    expect(find.textContaining('Evet anında gördüm!'), findsOneWidget);
    // Regression: send button must exit loading state and allow sending again.
    expect(find.byIcon(Icons.send_rounded), findsOneWidget);

    // 4f. Long-press own message -> Edit & Delete.
    await tester.longPress(find.textContaining('Evet anında gördüm!'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Düzenlenmiş mesaj');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Düzenlenmiş mesaj'), findsOneWidget);

    await tester.longPress(find.text('Düzenlenmiş mesaj'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Düzenlenmiş mesaj'), findsNothing);
  });

  testWidgets('E2E 5: Create post with NSFW toggle & Block/Report flows',
      (tester) async {
    final env = await bootApp(tester);

    // Switch to Create tab (+).
    await tester.tap(find.byIcon(Icons.add_box_outlined));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Verify NSFW switch exists and can be toggled.
    final nsfwSwitch = find.widgetWithText(SwitchListTile, 'NSFW');
    expect(nsfwSwitch, findsOneWidget);
    await tester.ensureVisible(nsfwSwitch);
    await tester.pumpAndSettle();
    await tester.tap(nsfwSwitch);
    await tester.pump();

    // Verify blockPerson & createPostReport via repository from app context.
    final repo = tester
        .element(find.byType(Scaffold).first)
        .read<LemmyRepository>();
    await repo.blockPerson(FakeLemmyServer.alicePersonId, true);
    await repo.blockCommunity(FakeLemmyServer.communityId, true);
    await repo.createPostReport(postId: 101, reason: 'spam');
    await repo.createCommentReport(commentId: 1025, reason: 'abuse');

    expect(env.server.blockedUsers.length, 1);
    expect(env.server.blockedCommunities.length, 1);
    expect(env.server.postReports.first['reason'], 'spam');
    expect(env.server.commentReports.first['reason'], 'abuse');
  });

  testWidgets(
      'E2E 6: Fresh install InstanceSetupScreen renders instances, connects, and enters anonymously',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsController();
    await settings.load();

    final server = FakeLemmyServer();
    final tokenStore = InMemoryTokenStore(null);

    await tester.pumpWidget(
      RemmyApp(
        settings: settings,
        httpClient: server.createClient(),
        tokenStore: tokenStore,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
    expect(find.text('Lemmy.World'), findsOneWidget);
    expect(find.text('lemmy.zip'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Lemmy.World'));
    await tester.pump();

    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
    expect(find.text('Lemmy Test'), findsOneWidget);
    // Browse anonymously button is FilledButton in _ConnectedView
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Embedded Video Post Without Thumbnail'), findsOneWidget);
  });

  testWidgets(
      'E2E 7: Switching tabs preserves Home Subscribed listing filter',
      (tester) async {
    await bootApp(tester);

    // Open listing dropdown ('All') and select 'Subscribed' on Home.
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscribed').last);
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Subscribed'), findsAtLeastNWidgets(1));

    // Switch to Inbox tab and back to Home tab.
    await tester.tap(find.byIcon(Icons.inbox_outlined));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // Home must still have Subscribed selected (All dropdown is gone).
    expect(find.text('Subscribed'), findsAtLeastNWidgets(1));
    expect(find.text('All'), findsNothing);
  });

  testWidgets(
      'E2E 8: Anonymous user can subscribe locally and view Subscribed feed',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'instance_url': 'https://lemmy.test',
      'onboarding_complete': true,
    });
    final settings = SettingsController();
    await settings.load();
    final server = FakeLemmyServer();
    final tokenStore = InMemoryTokenStore(null);

    await tester.pumpWidget(
      RemmyApp(
        settings: settings,
        httpClient: server.createClient(),
        tokenStore: tokenStore,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Switch to Discover tab and join 'Tech Talk' locally without logging in.
    await tester.tap(find.byIcon(Icons.travel_explore_outlined));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Tech Talk'), findsOneWidget);

    await tester.tap(find.text('Join').first);
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Joined'), findsAtLeastNWidgets(1));

    // Switch back to Home and select Subscribed feed.
    await tester.tap(find.byIcon(Icons.home_outlined));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tester.tap(find.text('All').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscribed').last);
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(find.text('Embedded Video Post Without Thumbnail'), findsOneWidget);
  });

  testWidgets(
      'E2E 9: Opening post marks it read, shows cross-posts and next-thread jump',
      (tester) async {
    final (:server, settings: _) = await bootApp(tester);

    await tester.tap(find.text('Embedded Video Post Without Thumbnail'));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 1));

    expect(server.markedReadPostIds, contains(101));
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -350),
    );
    await tester.pumpAndSettle();
    expect(find.text('Also posted in'), findsOneWidget);
  });
}
