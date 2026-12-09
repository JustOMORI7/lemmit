import 'package:flutter_test/flutter_test.dart';
import 'package:lemmit/core/content/content_policy.dart';
import 'package:lemmit/core/settings/app_settings.dart';
import 'package:lemmit/core/settings/settings_controller.dart';
import 'package:lemmit/core/theme/lemmit_colors.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ContentPolicy', () {
    test('hide blocks sensitive content', () {
      const policy = ContentPolicy(NsfwMode.hide);
      expect(policy.allows(false), isTrue);
      expect(policy.allows(true), isFalse);
      expect(policy.shouldBlur(true), isFalse);
    });

    test('blur allows and blurs sensitive content', () {
      const policy = ContentPolicy(NsfwMode.blur);
      expect(policy.allows(true), isTrue);
      expect(policy.shouldBlur(true), isTrue);
    });

    test('show allows without blur', () {
      const policy = ContentPolicy(NsfwMode.show);
      expect(policy.allows(true), isTrue);
      expect(policy.shouldBlur(true), isFalse);
    });
  });

  group('SettingsController', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('uses defaults on a fresh install', () async {
      final controller = SettingsController();
      await controller.load();
      expect(controller.themeId, LemmitThemeId.ember);
      expect(controller.accent, LemmitAccent.themeDefault);
      expect(controller.nsfwMode, NsfwMode.hide);
      expect(controller.feedImageMode, FeedImageMode.always);
      expect(controller.fontScale, 1.0);
    });

    test('persists theme, accent, nsfw and content options', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setTheme(LemmitThemeId.midnight);
      await controller.setAccent(LemmitAccent.teal);
      await controller.setNsfwMode(NsfwMode.blur);
      await controller.setBlurMedia(true);
      await controller.setFeedImageMode(FeedImageMode.wifiOnly);
      await controller.setFontScale(1.2);
      await controller.setCompactCards(true);

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.themeId, LemmitThemeId.midnight);
      expect(reloaded.accent, LemmitAccent.teal);
      expect(reloaded.nsfwMode, NsfwMode.blur);
      expect(reloaded.blurMedia, isTrue);
      expect(reloaded.feedImageMode, FeedImageMode.wifiOnly);
      expect(reloaded.fontScale, closeTo(1.2, 0.001));
      expect(reloaded.compactCards, isTrue);
    });

    test('resolves accent overrides on top of the base palette', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setTheme(LemmitThemeId.amoled);
      await controller.setAccent(LemmitAccent.green);
      expect(controller.colors.id, LemmitThemeId.amoled);
      expect(controller.colors.accent, LemmitAccent.green.color);
      expect(controller.colors.isLight, isFalse);
    });

    test('reset restores defaults', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setTheme(LemmitThemeId.paper);
      await controller.setNsfwMode(NsfwMode.show);
      await controller.reset();
      expect(controller.themeId, LemmitThemeId.ember);
      expect(controller.nsfwMode, NsfwMode.hide);
    });

    test('persists swipe and notification settings', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setSwipeEnabled(false);
      await controller.setPostSwipeRight(SwipeAction.downvote);
      await controller.setPostSwipeLeft(SwipeAction.reply);
      await controller.setNotificationsEnabled(true);
      await controller.setPollMinutes(30);
      await controller.setNotifyMentions(false);
      await controller.setUnifiedPushEnabled(true);
      await controller.setGatewayUrl('https://push.example.com');

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.swipeEnabled, isFalse);
      expect(reloaded.postSwipeRight, SwipeAction.downvote);
      expect(reloaded.postSwipeLeft, SwipeAction.reply);
      expect(reloaded.notificationsEnabled, isTrue);
      expect(reloaded.pollMinutes, 30);
      expect(reloaded.notifyMentions, isFalse);
      expect(reloaded.unifiedPushEnabled, isTrue);
      expect(reloaded.gatewayUrl, 'https://push.example.com');
    });

    test('persists data saver and image height modes', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setFeedImageMode(FeedImageMode.dataSaver);
      await controller.setImageHeightMode(PostImageHeight.natural);

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.feedImageMode, FeedImageMode.dataSaver);
      expect(reloaded.isDataSaver, isTrue);
      expect(reloaded.imageHeightMode, PostImageHeight.natural);
    });

    test('persists and sanitizes the download folder', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setDownloadFolder('My Pics!');
      expect(controller.downloadFolder, 'My Pics');

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.downloadFolder, 'My Pics');

      await controller.setDownloadFolder('///');
      expect(controller.downloadFolder, 'lemmit');
    });

    test('font scale is clamped to a safe range', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setFontScale(3);
      expect(controller.fontScale, lessThanOrEqualTo(1.35));
      await controller.setFontScale(0.1);
      expect(controller.fontScale, greaterThanOrEqualTo(0.85));
    });
  });
}
