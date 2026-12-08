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
  never('Never', 'Never load feed images automatically');

  const FeedImageMode(this.label, this.description);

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
    this.inlineMarkdownImages = false,
    this.defaultListing = PostListingType.all,
    this.defaultPostSort = PostSortType.hot,
    this.defaultCommentSort = CommentSortType.hot,
    this.rememberTab = true,
    this.haptics = true,
  });

  final LemmitThemeId themeId;
  final LemmitAccent accent;
  final double fontScale;
  final bool compactCards;
  final NsfwMode nsfwMode;
  final bool blurMedia;
  final FeedImageMode feedImageMode;
  final bool inlineMarkdownImages;
  final PostListingType defaultListing;
  final PostSortType defaultPostSort;
  final CommentSortType defaultCommentSort;
  final bool rememberTab;
  final bool haptics;

  AppSettings copyWith({
    LemmitThemeId? themeId,
    LemmitAccent? accent,
    double? fontScale,
    bool? compactCards,
    NsfwMode? nsfwMode,
    bool? blurMedia,
    FeedImageMode? feedImageMode,
    bool? inlineMarkdownImages,
    PostListingType? defaultListing,
    PostSortType? defaultPostSort,
    CommentSortType? defaultCommentSort,
    bool? rememberTab,
    bool? haptics,
  }) {
    return AppSettings(
      themeId: themeId ?? this.themeId,
      accent: accent ?? this.accent,
      fontScale: fontScale ?? this.fontScale,
      compactCards: compactCards ?? this.compactCards,
      nsfwMode: nsfwMode ?? this.nsfwMode,
      blurMedia: blurMedia ?? this.blurMedia,
      feedImageMode: feedImageMode ?? this.feedImageMode,
      inlineMarkdownImages: inlineMarkdownImages ?? this.inlineMarkdownImages,
      defaultListing: defaultListing ?? this.defaultListing,
      defaultPostSort: defaultPostSort ?? this.defaultPostSort,
      defaultCommentSort: defaultCommentSort ?? this.defaultCommentSort,
      rememberTab: rememberTab ?? this.rememberTab,
      haptics: haptics ?? this.haptics,
    );
  }
}
