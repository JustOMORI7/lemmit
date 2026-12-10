import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:remmy/core/settings/settings_controller.dart';
import 'package:remmy/core/theme/app_theme.dart';
import 'package:remmy/core/theme/remmy_colors.dart';
import 'package:remmy/data/models/post.dart';
import 'package:remmy/widgets/post_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

PostView _imagePost() {
  return PostView.fromJson({
    'post': {
      'id': 7,
      'name': 'A photo post',
      'creator_id': 1,
      'community_id': 2,
      'body': 'Some body text',
      'url': 'https://example.com/photo.jpg',
      'thumbnail_url': 'https://example.com/photo.jpg',
      'ap_id': 'https://example.com/post/7',
      'nsfw': false,
      'published': '2026-01-01T10:00:00Z',
      'url_content_type': 'image/jpeg',
    },
    'creator': {
      'id': 1,
      'name': 'alice',
      'avatar': null,
      'actor_id': 'https://example.com/u/alice',
      'published': '2025-01-01T00:00:00Z',
    },
    'community': {
      'id': 2,
      'name': 'pics',
      'title': 'Pics',
      'actor_id': 'https://example.com/c/pics',
      'nsfw': false,
    },
    'counts': {'comments': 3, 'score': 10, 'upvotes': 12, 'downvotes': 2},
    'my_vote': 0,
    'saved': false,
    'image_details': {
      'link': 'https://example.com/photo.jpg',
      'width': 1600,
      'height': 900,
      'content_type': 'image/jpeg',
    },
  });
}

Future<double> _cardHeight(WidgetTester tester, bool compact) async {
  SharedPreferences.setMockInitialValues({});
  final settings = SettingsController();
  await settings.load();
  await settings.setCompactCards(compact);
  await tester.pumpWidget(
    ChangeNotifierProvider<SettingsController>.value(
      value: settings,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AppTheme.build(RemmyColors.base(RemmyThemeId.ember)),
        home: Scaffold(
          body: SingleChildScrollView(
            child: PostCard(
              post: _imagePost(),
              onOpen: () {},
              onComments: () {},
              onVote: (_) {},
              onSave: () {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return tester.getSize(find.byType(PostCard)).height;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('compact cards are shorter with a side thumbnail',
      (tester) async {
    final compactHeight = await _cardHeight(tester, true);
    final normalHeight = await _cardHeight(tester, false);
    expect(compactHeight, lessThan(normalHeight));
    // Reddit-style: compact media is the small right-hand thumbnail, so the
    // gap should be dramatic, not a few pixels.
    expect(normalHeight - compactHeight, greaterThan(120));
  });
}
