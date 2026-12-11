import '../../core/utils/json.dart';
import 'community.dart';
import 'enums.dart';
import 'person.dart';

class ImageDetails {
  const ImageDetails({
    required this.link,
    this.width,
    this.height,
    this.contentType,
  });

  final String link;
  final int? width;
  final int? height;
  final String? contentType;

  double? get aspectRatio {
    final w = width;
    final h = height;
    if (w == null || h == null || w <= 0 || h <= 0) return null;
    return w / h;
  }

  factory ImageDetails.fromJson(JsonMap json) {
    return ImageDetails(
      link: jsonStringOr(json['link'], ''),
      width: jsonIntOrNull(json['width']),
      height: jsonIntOrNull(json['height']),
      contentType: jsonString(json['content_type']),
    );
  }
}

class Post {
  const Post({
    required this.id,
    required this.name,
    required this.creatorId,
    required this.communityId,
    this.body = '',
    this.url,
    this.thumbnailUrl,
    this.embedVideoUrl,
    this.apId = '',
    this.isNsfw = false,
    this.isRemoved = false,
    this.isDeleted = false,
    this.isLocked = false,
    this.published,
    this.urlContentType,
    this.altText,
  });

  final int id;
  final String name;
  final int creatorId;
  final int communityId;
  final String body;
  final String? url;
  final String? thumbnailUrl;
  final String? embedVideoUrl;
  final String apId;
  final bool isNsfw;
  final bool isRemoved;
  final bool isDeleted;
  final bool isLocked;
  final DateTime? published;
  final String? urlContentType;
  final String? altText;

  factory Post.fromJson(JsonMap json) {
    return Post(
      id: jsonInt(json['id']),
      name: jsonStringOr(json['name'], ''),
      creatorId: jsonInt(json['creator_id']),
      communityId: jsonInt(json['community_id']),
      body: jsonStringOr(json['body'], ''),
      url: _nonEmpty(jsonString(json['url'])),
      thumbnailUrl: _nonEmpty(jsonString(json['thumbnail_url'])),
      embedVideoUrl: _nonEmpty(jsonString(json['embed_video_url'])),
      apId: jsonStringOr(json['ap_id'], ''),
      isNsfw: jsonBool(json['nsfw']),
      isRemoved: jsonBool(json['removed']),
      isDeleted: jsonBool(json['deleted']),
      isLocked: jsonBool(json['locked']),
      published: jsonDate(json['published']),
      urlContentType: jsonString(json['url_content_type']),
      altText: _nonEmpty(jsonString(json['alt_text'])),
    );
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

class PostCounts {
  const PostCounts({
    this.comments = 0,
    this.score = 0,
    this.upvotes = 0,
    this.downvotes = 0,
    this.published,
    this.newestCommentTime,
  });

  final int comments;
  final int score;
  final int upvotes;
  final int downvotes;
  final DateTime? published;
  final DateTime? newestCommentTime;

  PostCounts copyWith({
    int? comments,
    int? score,
    int? upvotes,
    int? downvotes,
    DateTime? published,
    DateTime? newestCommentTime,
  }) {
    return PostCounts(
      comments: comments ?? this.comments,
      score: score ?? this.score,
      upvotes: upvotes ?? this.upvotes,
      downvotes: downvotes ?? this.downvotes,
      published: published ?? this.published,
      newestCommentTime: newestCommentTime ?? this.newestCommentTime,
    );
  }

  factory PostCounts.fromJson(JsonMap json) {
    return PostCounts(
      comments: jsonInt(json['comments']),
      score: jsonInt(json['score']),
      upvotes: jsonInt(json['upvotes']),
      downvotes: jsonInt(json['downvotes']),
      published: jsonDate(json['published']),
      newestCommentTime: jsonDate(json['newest_comment_time']),
    );
  }
}

class PostView {
  const PostView({
    required this.post,
    required this.creator,
    required this.community,
    required this.counts,
    this.myVote = 0,
    this.saved = false,
    this.subscription = SubscriptionState.notSubscribed,
    this.read = false,
    this.hidden = false,
    this.imageDetails,
  });

  final Post post;
  final Person creator;
  final Community community;
  final PostCounts counts;
  final int myVote;
  final bool saved;
  final SubscriptionState subscription;
  final bool read;
  final bool hidden;
  final ImageDetails? imageDetails;

  bool get isNsfw => post.isNsfw || community.isNsfw;

  /// True when a moderator removed this post.
  bool get isRemoved => post.isRemoved;

  /// True when the author deleted this post (and it wasn't also removed).
  bool get isAuthorDeleted => post.isDeleted && !post.isRemoved;

  /// Directly playable video URL (`embed_video_url` or direct video file),
  /// as opposed to a watch-page on YouTube/Vimeo which needs an external
  /// browser.
  String? get videoUrl {
    final embedded = post.embedVideoUrl;
    if (embedded != null && !_isExternalWatchPage(embedded)) {
      return embedded;
    }
    final url = post.url;
    if (url == null || _isExternalWatchPage(url)) return null;
    final contentType = post.urlContentType;
    if (contentType != null && contentType.startsWith('video/')) {
      return url;
    }
    if (_videoExtension.hasMatch(url)) return url;
    return null;
  }

  bool get isVideoPost => videoUrl != null;

  bool get isExternalVideoPage {
    final url = post.url;
    return url != null && _isExternalWatchPage(url);
  }

  static bool _isExternalWatchPage(String url) {
    final host = (Uri.tryParse(url)?.host ?? '').toLowerCase();
    return host.contains('youtube.') ||
        host == 'youtu.be' ||
        host.contains('vimeo.');
  }

  bool get isImagePost {
    final contentType = post.urlContentType;
    if (contentType != null && contentType.startsWith('image/')) return true;
    final url = post.url;
    if (url == null) return false;
    return _imageExtension.hasMatch(url);
  }

  /// The full-resolution original. Lemmy's `image_details.link` is a small
  /// pictrs proxy (often ~512px), which looks blurry stretched full-screen,
  /// so image posts always prefer the original post URL.
  String? get feedImageUrl {
    if (isImagePost) {
      final url = post.url;
      if (url != null && url.isNotEmpty) return url;
    }
    final details = imageDetails?.link;
    if (details != null) return details;
    return post.thumbnailUrl;
  }

  String? get detailImageUrl => feedImageUrl;

  double? get imageAspectRatio => imageDetails?.aspectRatio;

  String get link => post.apId.isNotEmpty
      ? post.apId
      : (post.url?.isNotEmpty ?? false)
          ? post.url!
          : '';

  String? get externalHost {
    final url = post.url;
    if (url == null || isImagePost) return null;
    return Uri.tryParse(url)?.host;
  }

  PostView copyWith({
    Post? post,
    Person? creator,
    Community? community,
    PostCounts? counts,
    int? myVote,
    bool? saved,
    SubscriptionState? subscription,
    bool? read,
    bool? hidden,
    ImageDetails? imageDetails,
  }) {
    return PostView(
      post: post ?? this.post,
      creator: creator ?? this.creator,
      community: community ?? this.community,
      counts: counts ?? this.counts,
      myVote: myVote ?? this.myVote,
      saved: saved ?? this.saved,
      subscription: subscription ?? this.subscription,
      read: read ?? this.read,
      hidden: hidden ?? this.hidden,
      imageDetails: imageDetails ?? this.imageDetails,
    );
  }

  factory PostView.fromJson(JsonMap json) {
    return PostView(
      post: Post.fromJson(jsonMap(json['post'])),
      creator: Person.fromJson(jsonMap(json['creator'])),
      community: Community.fromJson(jsonMap(json['community'])),
      counts: PostCounts.fromJson(jsonMap(json['counts'])),
      myVote: jsonInt(json['my_vote']),
      saved: jsonBool(json['saved']),
      subscription: SubscriptionState.fromApi(json['subscribed']),
      read: jsonBool(json['read']),
      hidden: jsonBool(json['hidden']),
      imageDetails: json['image_details'] == null
          ? null
          : ImageDetails.fromJson(jsonMap(json['image_details'])),
    );
  }

  static final RegExp _imageExtension = RegExp(
    r'\.(jpe?g|png|gif|webp|avif|bmp)(\?.*)?$',
    caseSensitive: false,
  );

  static final RegExp _videoExtension = RegExp(
    r'\.(mp4|webm|mov|mkv|m3u8|m4v|ogv)(\?.*)?$',
    caseSensitive: false,
  );
}
