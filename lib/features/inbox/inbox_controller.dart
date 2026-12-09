import '../../core/state/base_controller.dart';
import '../../data/models/notifications.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../shell/session_controller.dart';

enum InboxTab { replies, mentions }

/// Loads replies and mentions for the inbox.
class InboxController extends BaseController {
  InboxController({
    required LemmyRepository repository,
    required SessionController session,
  })  : _repository = repository,
        _session = session;

  final LemmyRepository _repository;
  final SessionController _session;

  InboxTab _tab = InboxTab.replies;
  List<NotificationItem> _items = <NotificationItem>[];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _nextPage = 1;
  Object? _error;
  Object? _loadMoreError;

  InboxTab get tab => _tab;
  List<NotificationItem> get items =>
      List<NotificationItem>.unmodifiable(_items);
  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  Object? get error => _error;
  Object? get loadMoreError => _loadMoreError;
  int get unreadCount => _items.where((item) => !item.isRead).length;

  Future<void> load() async {
    _loading = true;
    _error = null;
    _items = <NotificationItem>[];
    _nextPage = 1;
    _hasMore = true;
    notifySafely();
    try {
      final page = await _fetch(page: 1);
      _items = _visible(page.items);
      _nextPage = page.nextPage ?? 2;
      _hasMore = page.nextPage != null;
      _loading = false;
      notifySafely();
      await _session.refreshUnreadCounts();
    } on Object catch (error) {
      _loading = false;
      _error = error;
      notifySafely();
    }
  }

  Future<void> refresh() async {
    _error = null;
    try {
      final page = await _fetch(page: 1);
      _items = _visible(page.items);
      _nextPage = page.nextPage ?? 2;
      _hasMore = page.nextPage != null;
      notifySafely();
      await _session.refreshUnreadCounts();
    } on Object catch (error) {
      _error = error;
      notifySafely();
    }
  }

  Future<void> setTab(InboxTab tab) async {
    if (_tab == tab) return;
    _tab = tab;
    await load();
  }

  Future<void> loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    _loadingMore = true;
    _loadMoreError = null;
    notifySafely();
    final loadingPage = _nextPage;
    try {
      final page = await _fetch(page: loadingPage);
      final seen = _items.map((item) => item.key).toSet();
      for (final item in _visible(page.items)) {
        if (seen.add(item.key)) _items.add(item);
      }
      _nextPage = page.nextPage ?? loadingPage + 1;
      _hasMore = page.nextPage != null;
      _loadingMore = false;
      notifySafely();
    } on Object catch (error) {
      _loadingMore = false;
      _loadMoreError = error;
      notifySafely();
    }
  }

  Future<void> markRead(NotificationItem item) async {
    if (item.isRead) return;
    _replace(item.copyWith(isRead: true));
    try {
      if (item.isMention) {
        await _repository.markMentionRead(item.id, true);
      } else {
        await _repository.markReplyRead(item.id, true);
      }
      await _session.refreshUnreadCounts();
    } on Object {
      _replace(item);
      rethrow;
    }
  }

  Future<void> markAllRead() async {
    final unread = _items.where((item) => !item.isRead).toList();
    if (unread.isEmpty) return;
    for (final item in unread) {
      _replace(item.copyWith(isRead: true));
    }
    // Replies: prefer the bulk endpoint (single-reply route is gone on
    // newer Lemmy builds).
    if (_tab == InboxTab.replies) {
      try {
        await _repository.markAllAsRead();
        await _session.refreshUnreadCounts();
        return;
      } on Object {
        // Fall through to per-item marking for older instances.
      }
    }
    for (final item in unread) {
      try {
        if (item.isMention) {
          await _repository.markMentionRead(item.id, true);
        } else {
          await _repository.markReplyRead(item.id, true);
        }
      } on Object {
        // Leave the item unread if the instance rejected the change.
        _replace(item);
      }
    }
    await _session.refreshUnreadCounts();
  }

  List<NotificationItem> _visible(List<NotificationItem> items) => items;

  Future<NotificationPage> _fetch({required int page}) {
    switch (_tab) {
      case InboxTab.replies:
        return _repository.getReplies(page: page, limit: 30);
      case InboxTab.mentions:
        return _repository.getMentions(page: page, limit: 30);
    }
  }

  void _replace(NotificationItem item) {
    final index = _items.indexWhere((entry) => entry.key == item.key);
    if (index == -1) return;
    _items[index] = item;
    notifySafely();
  }
}
