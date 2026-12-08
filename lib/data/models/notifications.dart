import '../../core/utils/json.dart';
import 'comment.dart';

/// A reply or mention in the user's inbox.
///
/// Lemmy v3 returns two subtly different view shapes. Both are normalized into
/// this model so the UI has a single notification representation.
class NotificationItem {
  const NotificationItem({
    required this.id,
    required this.commentView,
    this.isRead = false,
    this.isMention = false,
  });

  final int id;
  final CommentView commentView;
  final bool isRead;
  final bool isMention;

  String get key => '${isMention ? 'mention' : 'reply'}-$id';

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      id: id,
      commentView: commentView,
      isRead: isRead ?? this.isRead,
      isMention: isMention,
    );
  }

  factory NotificationItem.fromReplyJson(JsonMap json) {
    final commentReply = jsonMap(json['comment_reply']);
    return NotificationItem(
      id: jsonInt(commentReply['id']),
      isRead: jsonBool(commentReply['read']),
      commentView: CommentView.fromJson(json),
    );
  }

  factory NotificationItem.fromMentionJson(JsonMap json) {
    final personMention = jsonMap(json['person_mention']);
    return NotificationItem(
      id: jsonInt(personMention['id']),
      isRead: jsonBool(personMention['read']),
      isMention: true,
      commentView: CommentView.fromJson(json),
    );
  }
}

class NotificationPage {
  const NotificationPage({required this.items, this.nextPage});

  final List<NotificationItem> items;
  final int? nextPage;
}
