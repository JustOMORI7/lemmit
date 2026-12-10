import '../../core/utils/json.dart';
import 'community.dart';
import 'enums.dart';
import 'person.dart';
import 'post.dart';

class Comment {
  const Comment({
    required this.id,
    required this.creatorId,
    required this.postId,
    required this.content,
    required this.path,
    this.apId = '',
    this.isRemoved = false,
    this.isDeleted = false,
    this.isDistinguished = false,
    this.published,
  });

  final int id;
  final int creatorId;
  final int postId;
  final String content;
  final String path;
  final String apId;
  final bool isRemoved;

  /// True when the author deleted this comment.
  final bool isDeleted;

  /// True when distinguished by a moderator.
  final bool isDistinguished;
  final DateTime? published;

  Comment copyWith({String? content}) {
    return Comment(
      id: id,
      creatorId: creatorId,
      postId: postId,
      content: content ?? this.content,
      path: path,
      apId: apId,
      isRemoved: isRemoved,
      isDeleted: isDeleted,
      isDistinguished: isDistinguished,
      published: published,
    );
  }

  List<int> get pathIds {
    return path
        .split('.')
        .map(int.tryParse)
        .whereType<int>()
        .where((id) => id > 0)
        .toList(growable: false);
  }

  int? get parentId {
    final ids = pathIds;
    return ids.length >= 2 ? ids[ids.length - 2] : null;
  }

  factory Comment.fromJson(JsonMap json) {
    return Comment(
      id: jsonInt(json['id']),
      creatorId: jsonInt(json['creator_id']),
      postId: jsonInt(json['post_id']),
      content: jsonStringOr(json['content'], ''),
      path: jsonStringOr(json['path'], ''),
      apId: jsonStringOr(json['ap_id'], ''),
      isRemoved: jsonBool(json['removed']),
      isDeleted: jsonBool(json['deleted']),
      isDistinguished: jsonBool(json['distinguished']),
      published: jsonDate(json['published']),
    );
  }
}

class CommentCounts {
  const CommentCounts({
    this.score = 0,
    this.upvotes = 0,
    this.downvotes = 0,
    this.childCount = 0,
    this.published,
  });

  final int score;
  final int upvotes;
  final int downvotes;
  final int childCount;
  final DateTime? published;

  CommentCounts copyWith({
    int? score,
    int? upvotes,
    int? downvotes,
    int? childCount,
  }) {
    return CommentCounts(
      score: score ?? this.score,
      upvotes: upvotes ?? this.upvotes,
      downvotes: downvotes ?? this.downvotes,
      childCount: childCount ?? this.childCount,
      published: published,
    );
  }

  factory CommentCounts.fromJson(JsonMap json) {
    return CommentCounts(
      score: jsonInt(json['score']),
      upvotes: jsonInt(json['upvotes']),
      downvotes: jsonInt(json['downvotes']),
      childCount: jsonInt(json['child_count']),
      published: jsonDate(json['published']),
    );
  }
}

class CommentView {
  const CommentView({
    required this.comment,
    required this.creator,
    required this.post,
    required this.community,
    required this.counts,
    this.myVote = 0,
    this.saved = false,
    this.creatorIsModerator = false,
    this.creatorIsAdmin = false,
    this.creatorBlocked = false,
    this.subscription = SubscriptionState.notSubscribed,
  });

  final Comment comment;
  final Person creator;
  final Post post;
  final Community community;
  final CommentCounts counts;
  final int myVote;
  final bool saved;
  final bool creatorIsModerator;
  final bool creatorIsAdmin;
  final bool creatorBlocked;
  final SubscriptionState subscription;

  CommentView copyWith({
    Comment? comment,
    Person? creator,
    Post? post,
    Community? community,
    CommentCounts? counts,
    int? myVote,
    bool? saved,
  }) {
    return CommentView(
      comment: comment ?? this.comment,
      creator: creator ?? this.creator,
      post: post ?? this.post,
      community: community ?? this.community,
      counts: counts ?? this.counts,
      myVote: myVote ?? this.myVote,
      saved: saved ?? this.saved,
      creatorIsModerator: creatorIsModerator,
      creatorIsAdmin: creatorIsAdmin,
      creatorBlocked: creatorBlocked,
      subscription: subscription,
    );
  }

  factory CommentView.fromJson(JsonMap json) {
    return CommentView(
      comment: Comment.fromJson(jsonMap(json['comment'])),
      creator: Person.fromJson(jsonMap(json['creator'])),
      post: Post.fromJson(jsonMap(json['post'])),
      community: Community.fromJson(jsonMap(json['community'])),
      counts: CommentCounts.fromJson(jsonMap(json['counts'])),
      myVote: jsonInt(json['my_vote']),
      saved: jsonBool(json['saved']),
      creatorIsModerator: jsonBool(json['creator_is_moderator']),
      creatorIsAdmin: jsonBool(json['creator_is_admin']),
      creatorBlocked: jsonBool(json['creator_blocked']),
      subscription: SubscriptionState.fromApi(json['subscribed']),
    );
  }
}
