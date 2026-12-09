import 'package:flutter/foundation.dart';

import '../../data/models/enums.dart';
import '../theme/lemmit_colors.dart';

/// How sensitive (NSFW) content is presented.
enum NsfwMode {
  hide('Hide', 'Never show sensitive posts or communities'),
  blur('Blur', 'Show sensitive posts behind a tap-to-reveal blur'),
  show('Show', 'Show sensitive posts normally');

  const NsfwMode(this.label, this.description);

  final String label;
  final String description;
}

/// When feed images are downloaded.
enum FeedImageMode {
  always('Always', 'Load images on any connection'),
  wifiOnly('Wi-Fi only', 'Load images only while on Wi-Fi'),
  dataSaver('Data saver', 'Load small thumbnails only to save data'),
  never('Never', 'Never load feed images automatically');

  const FeedImageMode(this.label, this.description);

  final String label;
  final String description;
}

/// Actions that can be bound to a horizontal swipe on a post card.
enum SwipeAction {
  none('None'),
  upvote('Upvote'),
  downvote('Downvote'),
  save('Save'),
  reply('Comments');

  const SwipeAction(this.label);

  final String label;
}

/// How post images are sized in feeds.
enum PostImageHeight {
  cropped('Cropped', 'Uniform height — images are center-cropped'),
  natural('Natural', 'Exact image height — nothing is cropped');

  const PostImageHeight(this.label, this.description);

  final String label;
  final String description;
}

@immutable
class AppSettings {
  const AppSettings({
    this.themeId = LemmitThemeId.ember,
    this.accent = LemmitAccent.themeDefault,
    this.fontScale = 1.0,
    this.compactCards = false,
    this.nsfwMode = NsfwMode.hide,
    this.blurMedia = false,
    this.feedImageMode = FeedImageMode.always,
    this.imageHeightMode = PostImageHeight.cropped,
    this.inlineMarkdownImages = false,
    this.defaultListing = PostListingType.all,
    this.defaultPostSort = PostSortType.hot,
    this.defaultCommentSort = CommentSortType.hot,
    this.rememberTab = true,
    this.haptics = true,
    this.swipeEnabled = true,
    this.postSwipeRight = SwipeAction.upvote,
    this.postSwipeLeft = SwipeAction.save,
    this.notificationsEnabled = false,
    this.pollMinutes = 15,
    this.notifyReplies = true,
    this.notifyMentions = true,
    this.notifyMessages = true,
    this.unifiedPushEnabled = false,
    this.gatewayUrl = '',
    this.downloadFolder = 'lemmit',
  });

  final LemmitThemeId themeId;
  final LemmitAccent accent;
  final double fontScale;
  final bool compactCards;
  final NsfwMode nsfwMode;
  final bool blurMedia;
  final FeedImageMode feedImageMode;
  final PostImageHeight imageHeightMode;
  final bool inlineMarkdownImages;
  final PostListingType defaultListing;
  final PostSortType defaultPostSort;
  final CommentSortType defaultCommentSort;
  final bool rememberTab;
  final bool haptics;
  final bool swipeEnabled;
  final SwipeAction postSwipeRight;
  final SwipeAction postSwipeLeft;
  final bool notificationsEnabled;
  final int pollMinutes;
  final bool notifyReplies;
  final bool notifyMentions;
  final bool notifyMessages;
  final bool unifiedPushEnabled;
  final String gatewayUrl;
  final String downloadFolder;

  AppSettings copyWith({
    LemmitThemeId? themeId,
    LemmitAccent? accent,
    double? fontScale,
    bool? compactCards,
    NsfwMode? nsfwMode,
    bool? blurMedia,
    FeedImageMode? feedImageMode,
    PostImageHeight? imageHeightMode,
    bool? inlineMarkdownImages,
    PostListingType? defaultListing,
    PostSortType? defaultPostSort,
    CommentSortType? defaultCommentSort,
    bool? rememberTab,
    bool? haptics,
    bool? swipeEnabled,
    SwipeAction? postSwipeRight,
    SwipeAction? postSwipeLeft,
    bool? notificationsEnabled,
    int? pollMinutes,
    bool? notifyReplies,
    bool? notifyMentions,
    bool? notifyMessages,
    bool? unifiedPushEnabled,
    String? gatewayUrl,
    String? downloadFolder,
  }) {
    return AppSettings(
      themeId: themeId ?? this.themeId,
      accent: accent ?? this.accent,
      fontScale: fontScale ?? this.fontScale,
      compactCards: compactCards ?? this.compactCards,
      nsfwMode: nsfwMode ?? this.nsfwMode,
      blurMedia: blurMedia ?? this.blurMedia,
      feedImageMode: feedImageMode ?? this.feedImageMode,
      imageHeightMode: imageHeightMode ?? this.imageHeightMode,
      inlineMarkdownImages: inlineMarkdownImages ?? this.inlineMarkdownImages,
      defaultListing: defaultListing ?? this.defaultListing,
      defaultPostSort: defaultPostSort ?? this.defaultPostSort,
      defaultCommentSort: defaultCommentSort ?? this.defaultCommentSort,
      rememberTab: rememberTab ?? this.rememberTab,
      haptics: haptics ?? this.haptics,
      swipeEnabled: swipeEnabled ?? this.swipeEnabled,
      postSwipeRight: postSwipeRight ?? this.postSwipeRight,
      postSwipeLeft: postSwipeLeft ?? this.postSwipeLeft,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      pollMinutes: pollMinutes ?? this.pollMinutes,
      notifyReplies: notifyReplies ?? this.notifyReplies,
      notifyMentions: notifyMentions ?? this.notifyMentions,
      notifyMessages: notifyMessages ?? this.notifyMessages,
      unifiedPushEnabled: unifiedPushEnabled ?? this.unifiedPushEnabled,
      gatewayUrl: gatewayUrl ?? this.gatewayUrl,
      downloadFolder: downloadFolder ?? this.downloadFolder,
    );
  }
}
