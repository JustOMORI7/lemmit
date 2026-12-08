import '../../core/utils/json.dart';
import 'person.dart';

class PrivateMessage {
  const PrivateMessage({
    required this.id,
    required this.creatorId,
    required this.recipientId,
    required this.content,
    this.read = false,
    this.deleted = false,
    this.published,
    this.apId = '',
  });

  final int id;
  final int creatorId;
  final int recipientId;
  final String content;
  final bool read;
  final bool deleted;
  final DateTime? published;
  final String apId;

  PrivateMessage copyWith({bool? read}) {
    return PrivateMessage(
      id: id,
      creatorId: creatorId,
      recipientId: recipientId,
      content: content,
      read: read ?? this.read,
      deleted: deleted,
      published: published,
      apId: apId,
    );
  }

  factory PrivateMessage.fromJson(JsonMap json) {
    return PrivateMessage(
      id: jsonInt(json['id']),
      creatorId: jsonInt(json['creator_id']),
      recipientId: jsonInt(json['recipient_id']),
      content: jsonStringOr(json['content'], ''),
      read: jsonBool(json['read']),
      deleted: jsonBool(json['deleted']),
      published: jsonDate(json['published']),
      apId: jsonStringOr(json['ap_id'], ''),
    );
  }
}

class PrivateMessageView {
  const PrivateMessageView({
    required this.message,
    required this.creator,
    required this.recipient,
  });

  final PrivateMessage message;
  final Person creator;
  final Person recipient;

  PrivateMessageView copyWith({bool? read}) {
    return PrivateMessageView(
      message: message.copyWith(read: read),
      creator: creator,
      recipient: recipient,
    );
  }

  factory PrivateMessageView.fromJson(JsonMap json) {
    return PrivateMessageView(
      message: PrivateMessage.fromJson(jsonMap(json['private_message'])),
      creator: Person.fromJson(jsonMap(json['creator'])),
      recipient: Person.fromJson(jsonMap(json['recipient'])),
    );
  }
}
