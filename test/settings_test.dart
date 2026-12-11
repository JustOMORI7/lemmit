import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/core/content/content_policy.dart';
import 'package:remmy/core/settings/app_settings.dart';
import 'package:remmy/core/settings/settings_controller.dart';
import 'package:remmy/core/theme/remmy_colors.dart';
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
      expect(controller.themeId, RemmyThemeId.ember);
      expect(controller.accent, RemmyAccent.themeDefault);
      expect(controller.nsfwMode, NsfwMode.hide);
      expect(controller.feedImageMode, FeedImageMode.always);
      expect(controller.fontScale, 1.0);
    });

    test('persists theme, accent, nsfw and content options', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setTheme(RemmyThemeId.midnight);
      await controller.setAccent(RemmyAccent.teal);
      await controller.setNsfwMode(NsfwMode.blur);
      await controller.setBlurMedia(true);
      await controller.setFeedImageMode(FeedImageMode.wifiOnly);
      await controller.setFontScale(1.2);
      await controller.setCompactCards(true);

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.themeId, RemmyThemeId.midnight);
      expect(reloaded.accent, RemmyAccent.teal);
      expect(reloaded.nsfwMode, NsfwMode.blur);
      expect(reloaded.blurMedia, isTrue);
      expect(reloaded.feedImageMode, FeedImageMode.wifiOnly);
      expect(reloaded.fontScale, closeTo(1.2, 0.001));
      expect(reloaded.compactCards, isTrue);
    });

    test('resolves accent overrides on top of the base palette', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setTheme(RemmyThemeId.amoled);
      await controller.setAccent(RemmyAccent.green);
      expect(controller.colors.id, RemmyThemeId.amoled);
      expect(controller.colors.accent, RemmyAccent.green.color);
      expect(controller.colors.isLight, isFalse);
    });

    test('reset restores defaults', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setTheme(RemmyThemeId.paper);
      await controller.setNsfwMode(NsfwMode.show);
      await controller.reset();
      expect(controller.themeId, RemmyThemeId.ember);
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
      await controller.setLiveNotificationsEnabled(true);
      await controller.setLiveNotificationIntervalSeconds(5);
      await controller.setNotifyMentions(false);

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.swipeEnabled, isFalse);
      expect(reloaded.postSwipeRight, SwipeAction.downvote);
      expect(reloaded.postSwipeLeft, SwipeAction.reply);
      expect(reloaded.notificationsEnabled, isTrue);
      expect(reloaded.pollMinutes, 30);
      expect(reloaded.liveNotificationsEnabled, isTrue);
      expect(reloaded.liveNotificationIntervalSeconds, 15);
      expect(reloaded.notifyMentions, isFalse);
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
      expect(controller.downloadFolder, 'remmy');
    });

    test('persists heavy swipe actions and distances', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setPostSwipeRightHeavy(SwipeAction.save);
      await controller.setPostSwipeLeftHeavy(SwipeAction.upvote);
      await controller.setSwipeLightPercent(15);
      await controller.setSwipeHeavyPercent(65);

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.postSwipeRightHeavy, SwipeAction.save);
      expect(reloaded.postSwipeLeftHeavy, SwipeAction.upvote);
      expect(reloaded.swipeLightPercent, 15);
      expect(reloaded.swipeHeavyPercent, 65);
    });

    test('material themes resolve to real Material 3 schemes', () async {
      final controller = SettingsController();
      await controller.load();

      await controller.setTheme(RemmyThemeId.materialDark);
      expect(controller.colorsFor(Brightness.dark).brightness, Brightness.dark);
      expect(
          controller.colorsFor(Brightness.dark).id, RemmyThemeId.materialDark);
      expect(controller.effectiveBrightness(Brightness.light), Brightness.dark);

      await controller.setTheme(RemmyThemeId.materialLight);
      expect(
          controller.colorsFor(Brightness.dark).brightness, Brightness.light);
      expect(controller.effectiveBrightness(Brightness.dark), Brightness.light);

      // Dynamic falls back to a seed scheme when the system provides none,
      // and follows platform brightness.
      await controller.setTheme(RemmyThemeId.dynamicSystem);
      expect(
          controller.effectiveBrightness(Brightness.light), Brightness.light);
      expect(controller.effectiveBrightness(Brightness.dark), Brightness.dark);
      expect(controller.colorsFor(Brightness.dark).brightness, Brightness.dark);

      // Regular presets stay untouched.
      await controller.setTheme(RemmyThemeId.ember);
      expect(controller.colorsFor(Brightness.light).background,
          const Color(0xFF0E1113));
    });

    test('persists the chosen language (empty = system)', () async {
      final controller = SettingsController();
      await controller.load();
      expect(controller.locale, isNull);

      await controller.setLocaleCode('tr');
      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.localeCode, 'tr');
      expect(reloaded.locale?.languageCode, 'tr');
    });

    test('persists post layout mode (wide by default)', () async {
      final controller = SettingsController();
      await controller.load();
      expect(controller.postLayout, PostLayoutMode.wide);

      await controller.setPostLayout(PostLayoutMode.cards);
      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.postLayout, PostLayoutMode.cards);
    });

    test('font scale is clamped to a safe range', () async {
      final controller = SettingsController();
      await controller.load();
      await controller.setFontScale(3);
      expect(controller.fontScale, lessThanOrEqualTo(1.35));
      await controller.setFontScale(0.1);
      expect(controller.fontScale, greaterThanOrEqualTo(0.85));
    });

    test('persists and clamps new UI customization settings', () async {
      SharedPreferences.setMockInitialValues({});
      final controller = SettingsController();
      await controller.load();

      await controller.setCardRadius(30);
      await controller.setCardSpacing(-2);
      await controller.setShowAvatars(false);
      await controller.setShowBodyPreview(false);
      await controller.setShowNavLabels(false);
      await controller.setShowShareButton(false);

      final reloaded = SettingsController();
      await reloaded.load();
      expect(reloaded.cardRadius, 24.0);
      expect(reloaded.cardSpacing, 0.0);
      expect(reloaded.showAvatars, isFalse);
      expect(reloaded.showBodyPreview, isFalse);
      expect(reloaded.showNavLabels, isFalse);
      expect(reloaded.showShareButton, isFalse);

      await reloaded.reset();
      expect(reloaded.cardRadius, 16.0);
      expect(reloaded.cardSpacing, 5.0);
      expect(reloaded.showAvatars, isTrue);
      expect(reloaded.showBodyPreview, isTrue);
      expect(reloaded.showNavLabels, isTrue);
      expect(reloaded.showShareButton, isTrue);
    });
  });
}
