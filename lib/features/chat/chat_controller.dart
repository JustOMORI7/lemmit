import '../../core/api/api_exception.dart';
import '../../core/state/base_controller.dart';
import '../../data/models/messaging.dart';
import '../../data/models/person.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../shell/session_controller.dart';

class ConversationSummary {
  const ConversationSummary({
    required this.person,
    required this.latest,
    required this.unreadCount,
  });

  final Person person;
  final PrivateMessageView latest;
  final int unreadCount;
}

/// Loads private messages and groups them into conversations by participant.
class ChatController extends BaseController {
  ChatController({
    required LemmyRepository repository,
    required SessionController session,
  })  : _repository = repository,
        _session = session;

  final LemmyRepository _repository;
  final SessionController _session;

  List<PrivateMessageView> _messages = <PrivateMessageView>[];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _nextPage = 1;
  Object? _error;
  Object? _loadMoreError;

  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  Object? get error => _error;
  Object? get loadMoreError => _loadMoreError;

  int get myId => _session.myUser?.person.id ?? 0;

  List<ConversationSummary> get conversations {
    final grouped = <int, List<PrivateMessageView>>{};
    for (final item in _messages) {
      final other = item.creator.id == myId ? item.recipient : item.creator;
      grouped.putIfAbsent(other.id, () => <PrivateMessageView>[]).add(item);
    }
    final summaries = <ConversationSummary>[];
    grouped.forEach((id, messages) {
      messages.sort((a, b) {
        final dateA = a.message.published ?? DateTime(0);
        final dateB = b.message.published ?? DateTime(0);
        return dateA.compareTo(dateB);
      });
      final latest = messages.last;
      final other =
          latest.creator.id == myId ? latest.recipient : latest.creator;
      final unread = messages.where((item) {
        return item.message.creatorId != myId && !item.message.read;
      }).length;
      summaries.add(
        ConversationSummary(
          person: other,
          latest: latest,
          unreadCount: unread,
        ),
      );
    });
    summaries.sort((a, b) {
      final dateA = a.latest.message.published ?? DateTime(0);
      final dateB = b.latest.message.published ?? DateTime(0);
      return dateB.compareTo(dateA);
    });
    return summaries;
  }

  Future<void> load() async {
    _loading = true;
    _error = null;
    _messages = <PrivateMessageView>[];
    _nextPage = 1;
    _hasMore = true;
    notifySafely();
    try {
      final page = await _repository.getPrivateMessages(page: 1, limit: 50);
      _messages = page.messages;
      _nextPage = page.nextPage ?? 2;
      _hasMore = page.nextPage != null;
      _loading = false;
      notifySafely();
    } on Object catch (error) {
      _loading = false;
      _error = error;
      notifySafely();
    }
  }

  Future<void> refresh() async {
    _error = null;
    try {
      final page = await _repository.getPrivateMessages(page: 1, limit: 50);
      _messages = page.messages;
      _nextPage = page.nextPage ?? 2;
      _hasMore = page.nextPage != null;
      notifySafely();
    } on Object catch (error) {
      _error = error;
      notifySafely();
    }
  }

  Future<void> loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    _loadingMore = true;
    _loadMoreError = null;
    notifySafely();
    final pageNumber = _nextPage;
    try {
      final page = await _repository.getPrivateMessages(
        page: pageNumber,
        limit: 50,
      );
      final seen = _messages.map((item) => item.message.id).toSet();
      for (final item in page.messages) {
        if (seen.add(item.message.id)) _messages.add(item);
      }
      _nextPage = page.nextPage ?? pageNumber + 1;
      _hasMore = page.nextPage != null;
      _loadingMore = false;
      notifySafely();
    } on Object catch (error) {
      _loadingMore = false;
      _loadMoreError = error;
      notifySafely();
    }
  }
}

/// A single private-message thread with another account.
class ConversationController extends BaseController {
  ConversationController({
    required LemmyRepository repository,
    required SessionController session,
    required this.person,
  })  : _repository = repository,
        _session = session;

  final LemmyRepository _repository;
  final SessionController _session;
  final Person person;

  List<PrivateMessageView> _messages = <PrivateMessageView>[];
  bool _loading = true;
  bool _sending = false;
  Object? _error;

  List<PrivateMessageView> get messages =>
      List<PrivateMessageView>.unmodifiable(_messages);
  bool get loading => _loading;
  bool get sending => _sending;
  Object? get error => _error;

  int get myId => _session.myUser?.person.id ?? 0;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifySafely();
    try {
      final collected = <PrivateMessageView>[];
      var page = 1;
      var hasMore = true;
      while (page <= 4 && hasMore) {
        final result = await _repository.getPrivateMessages(
          page: page,
          limit: 50,
        );
        collected.addAll(
          result.messages.where(
            (item) =>
                item.creator.id == person.id || item.recipient.id == person.id,
          ),
        );
        hasMore = result.nextPage != null;
        page += 1;
      }
      collected.sort((a, b) {
        final dateA = a.message.published ?? DateTime(0);
        final dateB = b.message.published ?? DateTime(0);
        return dateA.compareTo(dateB);
      });
      _messages = collected;
      _loading = false;
      notifySafely();
      await _markReceivedRead();
    } on Object catch (error) {
      _loading = false;
      _error = error;
      notifySafely();
    }
  }

  Future<void> refresh() => load();

  Future<void> _markReceivedRead() async {
    final unread = _messages.where((item) {
      return item.message.creatorId != myId && !item.message.read;
    }).toList();
    if (unread.isEmpty) return;
    for (final item in unread) {
      try {
        await _repository.markPrivateMessageRead(item.message.id, true);
        _replace(item.copyWith(read: true));
      } on Object {
        // Ignore individual read receipts.
      }
    }
    await _session.refreshUnreadCounts();
  }

  Future<void> send(String content) async {
    final text = content.trim();
    if (text.isEmpty) return;
    if (!_session.isAuthenticated) {
      throw const ApiException('Sign in to send messages.');
    }
    _sending = true;
    notifySafely();
    try {
      final sent = await _repository.sendPrivateMessage(
        recipientId: person.id,
        content: text,
      );
      _messages.add(sent);
      _sending = false;
      notifySafely();
    } on Object {
      _sending = false;
      notifySafely();
      rethrow;
    }
  }

  void _replace(PrivateMessageView item) {
    final index =
        _messages.indexWhere((entry) => entry.message.id == item.message.id);
    if (index == -1) return;
    _messages[index] = item;
    notifySafely();
  }
}
