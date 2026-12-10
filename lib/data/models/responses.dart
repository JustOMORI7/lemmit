import '../../core/utils/json.dart';
import 'comment.dart';
import 'community.dart';
import 'messaging.dart';
import 'notifications.dart';
import 'person.dart';
import 'post.dart';

class PostPage {
  const PostPage({required this.posts, this.nextCursor});

  final List<PostView> posts;

  /// Lemmy 0.19.4+ returns an opaque cursor in `next_page`. Older instances
  /// may omit it and expect offset pagination instead.
  final String? nextCursor;

  factory PostPage.fromJson(JsonMap json) {
    final cursor = jsonString(json['next_page']);
    return PostPage(
      posts:
          jsonMapList(json[l.postsCountLabel]).map(PostView.fromJson).toList(),
      nextCursor: cursor == null || cursor.isEmpty ? null : cursor,
    );
  }
}

class CommentPage {
  const CommentPage({required this.comments});

  final List<CommentView> comments;

  factory CommentPage.fromJson(JsonMap json) {
    return CommentPage(
      comments: jsonMapList(json[l.commentCountLabel])
          .map(CommentView.fromJson)
          .toList(),
    );
  }
}

class CommunityPage {
  const CommunityPage({required this.communities});

  final List<CommunityView> communities;

  factory CommunityPage.fromJson(JsonMap json) {
    return CommunityPage(
      communities:
          jsonMapList(json['communities']).map(CommunityView.fromJson).toList(),
    );
  }
}

class PrivateMessagePage {
  const PrivateMessagePage({required this.messages, this.nextPage});

  final List<PrivateMessageView> messages;
  final int? nextPage;

  factory PrivateMessagePage.fromJson(JsonMap json) {
    return PrivateMessagePage(
      messages: jsonMapList(json['private_messages'])
          .map(PrivateMessageView.fromJson)
          .toList(),
    );
  }
}

class SearchResults {
  const SearchResults({
    this.posts = const <PostView>[],
    this.comments = const <CommentView>[],
    this.communities = const <CommunityView>[],
    this.users = const <PersonView>[],
  });

  final List<PostView> posts;
  final List<CommentView> comments;
  final List<CommunityView> communities;
  final List<PersonView> users;

  factory SearchResults.fromJson(JsonMap json) {
    return SearchResults(
      posts:
          jsonMapList(json[l.postsCountLabel]).map(PostView.fromJson).toList(),
      comments: jsonMapList(json[l.commentCountLabel])
          .map(CommentView.fromJson)
          .toList(),
      communities:
          jsonMapList(json['communities']).map(CommunityView.fromJson).toList(),
      users: jsonMapList(json['users']).map(PersonView.fromJson).toList(),
    );
  }
}

class PostResponse {
  const PostResponse({required this.postView});

  final PostView postView;

  factory PostResponse.fromJson(JsonMap json) {
    return PostResponse(
        postView: PostView.fromJson(jsonMap(json['post_view'])));
  }
}

class CommentResponse {
  const CommentResponse({required this.commentView});

  final CommentView commentView;

  factory CommentResponse.fromJson(JsonMap json) {
    return CommentResponse(
      commentView: CommentView.fromJson(jsonMap(json['comment_view'])),
    );
  }
}

class CommunityResponse {
  const CommunityResponse({required this.communityView});

  final CommunityView communityView;

  factory CommunityResponse.fromJson(JsonMap json) {
    return CommunityResponse(
      communityView: CommunityView.fromJson(jsonMap(json['community_view'])),
    );
  }
}

class UserResponse {
  const UserResponse({
    required this.personView,
    this.posts = const <PostView>[],
    this.comments = const <CommentView>[],
  });

  final PersonView personView;
  final List<PostView> posts;
  final List<CommentView> comments;

  factory UserResponse.fromJson(JsonMap json) {
    return UserResponse(
      personView: PersonView.fromJson(jsonMap(json['person_view'])),
      posts:
          jsonMapList(json[l.postsCountLabel]).map(PostView.fromJson).toList(),
      comments: jsonMapList(json[l.commentCountLabel])
          .map(CommentView.fromJson)
          .toList(),
    );
  }
}

class ReplyPage {
  const ReplyPage({required this.items, this.nextPage});

  final List<NotificationItem> items;
  final int? nextPage;
}

class MentionPage {
  const MentionPage({required this.items, this.nextPage});

  final List<NotificationItem> items;
  final int? nextPage;
}
