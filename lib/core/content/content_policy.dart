import 'package:material_ui/material_ui.dart';

import '../../data/models/community.dart';
import '../../data/models/post.dart';
import '../settings/app_settings.dart';
import '../settings/settings_controller.dart';

/// Central place that decides whether sensitive content is hidden, blurred or
/// shown. Keeping this out of the API controllers means changing the setting
/// takes effect immediately without re-fetching.
class ContentPolicy {
  const ContentPolicy(this.mode);

  final NsfwMode mode;

  static ContentPolicy of(BuildContext context) =>
      ContentPolicy(maybeSettings(context)?.nsfwMode ?? NsfwMode.hide);

  static const hidden = ContentPolicy(NsfwMode.hide);

  bool get hidesSensitive => mode == NsfwMode.hide;
  bool get blursSensitive => mode == NsfwMode.blur;
  bool get showsSensitive => mode == NsfwMode.show;

  bool allows(bool sensitive) => !sensitive || mode != NsfwMode.hide;
  bool shouldBlur(bool sensitive) => sensitive && mode == NsfwMode.blur;

  bool allowsPost(PostView post) => allows(post.isNsfw);
  bool allowsCommunity(CommunityView community) =>
      allows(community.community.isNsfw);
  bool shouldBlurPost(PostView post) => shouldBlur(post.isNsfw);
  bool shouldBlurCommunity(CommunityView community) =>
      shouldBlur(community.community.isNsfw);

  List<PostView> visiblePosts(Iterable<PostView> posts) =>
      posts.where(allowsPost).toList(growable: false);

  List<CommunityView> visibleCommunities(Iterable<CommunityView> communities) =>
      communities.where(allowsCommunity).toList(growable: false);
}
