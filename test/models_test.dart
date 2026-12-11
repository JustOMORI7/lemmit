import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/data/models/enums.dart';
import 'package:remmy/data/models/post.dart';
import 'package:remmy/data/models/comment.dart';
import 'package:remmy/data/models/responses.dart';
import 'package:remmy/data/models/site.dart';

Map<String, dynamic> _person(int id, String name) => {
      'id': id,
      'name': name,
      'display_name': null,
      'avatar': 'https://example.com/avatar.png',
      'actor_id': 'https://example.com/u/$name',
      'bot_account': false,
      'local': true,
      'published': '2025-01-02T03:04:05Z',
    };

Map<String, dynamic> _community(int id, String name, {bool nsfw = false}) => {
      'id': id,
      'name': name,
      'title': 'Community $name',
      'description': 'A place for $name',
      'actor_id': 'https://example.com/c/$name',
      'nsfw': nsfw,
      'local': true,
    };

Map<String, dynamic> _postView({bool nsfw = false, bool image = false}) => {
      'post': {
        'id': 42,
        'name': 'A test post',
        'creator_id': 7,
        'community_id': 9,
        'body': 'Some **markdown** body',
        'url': image ? 'https://example.com/photo.jpg' : null,
        'thumbnail_url': null,
        'ap_id': 'https://example.com/post/42',
        'nsfw': nsfw,
        'removed': false,
        'deleted': false,
        'locked': false,
        'published': '2026-01-01T10:00:00Z',
        'url_content_type': image ? 'image/jpeg' : null,
      },
      'creator': _person(7, 'alice'),
      'community': _community(9, 'news', nsfw: nsfw),
      'counts': {
        'comments': 5,
        'score': 12,
        'upvotes': 14,
        'downvotes': 2,
        'published': '2026-01-01T10:00:00Z',
      },
      'my_vote': 1,
      'saved': true,
      'subscribed': 'Subscribed',
      'read': false,
      'hidden': false,
      'image_details': image
          ? {
              'link': 'https://example.com/full.jpg',
              'width': 1600,
              'height': 900,
              'content_type': 'image/jpeg',
            }
          : null,
    };

void main() {
  group('PostView', () {
    test('parses counts, votes and subscription state', () {
      final view = PostView.fromJson(_postView());
      expect(view.post.id, 42);
      expect(view.post.name, 'A test post');
      expect(view.creator.name, 'alice');
      expect(view.community.name, 'news');
      expect(view.counts.score, 12);
      expect(view.counts.comments, 5);
      expect(view.myVote, 1);
      expect(view.saved, isTrue);
      expect(view.subscription, SubscriptionState.subscribed);
      expect(view.isNsfw, isFalse);
      expect(view.link, 'https://example.com/post/42');
      expect(view.externalHost, isNull);
    });

    test('detects NSFW at post or community level', () {
      expect(PostView.fromJson(_postView(nsfw: true)).isNsfw, isTrue);
    });

    test('uses image details and thumbnail fallbacks', () {
      final view = PostView.fromJson(_postView(image: true));
      expect(view.isImagePost, isTrue);
      // The original post URL wins: image_details.link is only a small
      // pictrs proxy (~512px) and looks blurry full-screen.
      expect(view.detailImageUrl, 'https://example.com/photo.jpg');
      expect(view.feedImageUrl, 'https://example.com/photo.jpg');
      expect(view.imageAspectRatio, closeTo(16 / 9, 0.001));
      expect(view.externalHost, isNull);
    });

    test('copyWith updates vote without losing data', () {
      final view = PostView.fromJson(_postView());
      final updated = view.copyWith(
        myVote: -1,
        counts: view.counts.copyWith(score: 10),
      );
      expect(updated.myVote, -1);
      expect(updated.counts.score, 10);
      expect(updated.post.id, 42);
      expect(updated.creator.name, 'alice');
    });

    test('detects direct video URLs and embed_video_url', () {
      final direct = PostView.fromJson({
        ..._postView(),
        'post': {
          ...(_postView()['post'] as Map<String, dynamic>),
          'url': 'https://cdn.example/clip.mp4',
          'url_content_type': 'video/mp4',
        },
      });
      expect(direct.isVideoPost, isTrue);
      expect(direct.videoUrl, 'https://cdn.example/clip.mp4');

      final embedded = PostView.fromJson({
        ..._postView(),
        'post': {
          ...(_postView()['post'] as Map<String, dynamic>),
          'url': 'https://peertube.example/w/1234',
          'embed_video_url': 'https://peertube.example/stream/1234.mp4',
        },
      });
      expect(embedded.isVideoPost, isTrue);
      expect(embedded.videoUrl, 'https://peertube.example/stream/1234.mp4');
    });

    test('missing fields never crash parsing', () {
      final view = PostView.fromJson(const <String, dynamic>{});
      expect(view.post.id, 0);
      expect(view.post.name, '');
      expect(view.counts.score, 0);
      expect(view.subscription, SubscriptionState.notSubscribed);
    });
  });

  group('Comment', () {
    Map<String, dynamic> commentJson() => {
          'comment': {
            'id': 3,
            'creator_id': 7,
            'post_id': 42,
            'content': 'hello',
            'path': '0.1.2.3',
            'ap_id': 'https://example.com/comment/3',
            'removed': false,
            'deleted': false,
            'published': '2026-01-01T10:00:00Z',
          },
          'creator': _person(7, 'alice'),
          'post': _postView()['post'],
          'community': _community(9, 'news'),
          'counts': {
            'score': 4,
            'upvotes': 5,
            'downvotes': 1,
            'child_count': 0,
            'published': '2026-01-01T10:00:00Z',
          },
          'my_vote': 0,
          'saved': false,
          'creator_is_moderator': true,
        };

    test('parses path and parent id', () {
      final view = CommentView.fromJson(commentJson());
      expect(view.comment.pathIds, [1, 2, 3]);
      expect(view.comment.parentId, 2);
      expect(view.counts.score, 4);
      expect(view.creatorIsModerator, isTrue);
    });

    test('root comments have no parent', () {
      final json = commentJson();
      (json['comment'] as Map<String, dynamic>)['path'] = '0.3';
      final view = CommentView.fromJson(json);
      expect(view.comment.parentId, isNull);
    });
  });

  group('SearchResults', () {
    test('parses posts, comments, communities and users', () {
      final results = SearchResults.fromJson({
        'posts': [_postView()],
        'comments': [
          {
            'comment': {
              'id': 1,
              'creator_id': 7,
              'post_id': 42,
              'content': 'a comment',
              'path': '0.1',
            },
            'creator': _person(7, 'alice'),
            'post': _postView()['post'],
            'community': _community(9, 'news'),
            'counts': {'score': 1},
          },
        ],
        'communities': [_community(9, 'news')],
        'users': [_person(7, 'alice')],
      });
      expect(results.posts, hasLength(1));
      expect(results.comments, hasLength(1));
      expect(results.comments.first.comment.content, 'a comment');
      expect(results.communities, hasLength(1));
      expect(results.users, hasLength(1));
    });

    test('absorbs missing result arrays', () {
      final results = SearchResults.fromJson(const {});
      expect(results.posts, isEmpty);
      expect(results.comments, isEmpty);
      expect(results.communities, isEmpty);
      expect(results.users, isEmpty);
    });
  });

  group('Site models', () {
    test('parses unread counts and inbox total', () {
      final unread = UnreadCount.fromJson({
        'replies': 2,
        'mentions': 3,
        'private_messages': 4,
      });
      expect(unread.replies, 2);
      expect(unread.mentions, 3);
      expect(unread.privateMessages, 4);
      expect(unread.inboxTotal, 5);
    });

    test('parses site info and my user', () {
      final response = SiteResponse.fromJson({
        'site_view': {
          'site': {
            'id': 1,
            'name': 'Test Lemmy',
            'description': 'Hello',
          },
          'local_site': {
            'private_instance': false,
            'enable_downvotes': true,
            'enable_nsfw': false,
            'registration_mode': 'Open',
          },
          'counts': {
            'users': 100,
            'posts': 20,
            'comments': 30,
            'communities': 4,
            'users_active_month': 50,
          },
        },
        'version': '0.19.11',
        'my_user': {
          'local_user_view': {
            'local_user': {'admin': true},
            'person': _person(7, 'alice'),
            'counts': {'post_count': 3, 'comment_count': 8},
          },
        },
      });
      expect(response.site.name, 'Test Lemmy');
      expect(response.site.version, '0.19.11');
      expect(response.site.counts.users, 100);
      expect(response.myUser, isNotNull);
      expect(response.myUser!.person.name, 'alice');
      expect(response.myUser!.personView.counts.commentCount, 8);
      expect(response.myUser!.isAdmin, isTrue);
    });

    test('tolerates a site response without my_user', () {
      final response = SiteResponse.fromJson({
        'site_view': {
          'site': {'id': 1, 'name': 'Anonymous Lemmy'},
          'local_site': {},
          'counts': {},
        },
        'version': '0.19.11',
      });
      expect(response.myUser, isNull);
      expect(response.site.name, 'Anonymous Lemmy');
    });
  });
}
