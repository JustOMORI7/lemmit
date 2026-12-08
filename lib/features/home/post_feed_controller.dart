import '../../core/api/api_exception.dart';
import '../../core/state/base_controller.dart';
import '../../data/models/enums.dart';
import '../../data/models/post.dart';
import '../../data/repositories/lemmy_repository.dart';
import '../shell/session_controller.dart';

/// Paginated post feed used by Home, communities and saved posts.
class PostFeedController extends BaseController {
  PostFeedController({
    required LemmyRepository repository,
    required SessionController session,
    PostListingType listingType = PostListingType.all,
    PostSortType sort = PostSortType.hot,
    this.communityId,
    this.savedOnly = false,
    this.pageSize = 20,
  })  : _repository = repository,
        _session = session,
        _listingType = listingType,
        _sort = sort;

  final LemmyRepository _repository;
  final SessionController _session;
  final int? communityId;
  final bool savedOnly;
  final int pageSize;

  PostListingType _listingType;
  PostSortType _sort;
  final List<PostView> _posts = <PostView>[];
  Set<int> _seenIds = <int>{};

  bool _initialLoading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _cursor;
  int _nextPage = 1;
  Object? _error;
  Object? _loadMoreError;

  List<PostView> get posts => List<PostView>.unmodifiable(_posts);
  bool get initialLoading => _initialLoading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  bool get isEmpty => !_initialLoading && _error == null && _posts.isEmpty;
  Object? get error => _error;
  Object? get loadMoreError => _loadMoreError;
  PostListingType get listingType => _listingType;
  PostSortType get sort => _sort;

  Future<void> loadInitial() => _loadFirstPage(showSpinner: true);

  Future<void> refresh() => _loadFirstPage(showSpinner: false);

  Future<void> _loadFirstPage({required bool showSpinner}) async {
    if (showSpinner) {
      _initialLoading = true;
    }
    _error = null;
    _loadMoreError = null;
    notifySafely();

    try {
      List<PostView> collected = <PostView>[];
      String? cursor;
      var page = 1;
      var hasMore = true;
      var attempts = 0;

      while (attempts < 4) {
        final result = await _repository.getPosts(
          listingType: _listingType,
          sort: _sort,
          page: page,
          limit: pageSize,
          communityId: communityId,
          savedOnly: savedOnly,
          pageCursor: cursor,
        );
        final visible = result.posts.where((p) => !p.isNsfw).toList();
        collected.addAll(visible);
        cursor = result.nextCursor;
        hasMore = cursor != null || result.posts.length >= pageSize;
        page += 1;
        attempts += 1;
        if (visible.isNotEmpty || !hasMore) break;
      }

      _posts
        ..clear()
        ..addAll(_deduplicate(collected));
      _seenIds = _posts.map((post) => post.post.id).toSet();
      _cursor = cursor;
      _nextPage = page;
      _hasMore = hasMore;
      _initialLoading = false;
      notifySafely();
    } on Object catch (error) {
      _initialLoading = false;
      _error = error;
      notifySafely();
    }
  }

  Future<void> loadMore() async {
    if (_initialLoading || _loadingMore || !_hasMore) return;
    _loadingMore = true;
    _loadMoreError = null;
    notifySafely();

    var attempts = 0;
    var added = 0;
    try {
      while (attempts < 3 && added == 0 && _hasMore) {
        final result = await _repository.getPosts(
          listingType: _listingType,
          sort: _sort,
          page: _nextPage,
          limit: pageSize,
          communityId: communityId,
          savedOnly: savedOnly,
          pageCursor: _cursor,
        );
        final visible = result.posts.where((p) => !p.isNsfw).toList();
        for (final post in visible) {
          if (_seenIds.add(post.post.id)) {
            _posts.add(post);
            added += 1;
          }
        }
        _cursor = result.nextCursor;
        _hasMore = _cursor != null || result.posts.length >= pageSize;
        _nextPage += 1;
        attempts += 1;
      }
      _loadingMore = false;
      notifySafely();
    } on Object catch (error) {
      _loadingMore = false;
      _loadMoreError = error;
      notifySafely();
    }
  }

  Future<void> setListing(PostListingType listingType) async {
    if (_listingType == listingType) return;
    _listingType = listingType;
    _resetPagination();
    await _loadFirstPage(showSpinner: true);
  }

  Future<void> setSort(PostSortType sort) async {
    if (_sort == sort) return;
    _sort = sort;
    _resetPagination();
    await _loadFirstPage(showSpinner: true);
  }

  void _resetPagination() {
    _posts.clear();
    _seenIds = <int>{};
    _cursor = null;
    _nextPage = 1;
    _hasMore = true;
    _error = null;
    _loadMoreError = null;
  }

  void replacePost(PostView updated) {
    final index = _posts.indexWhere((post) => post.post.id == updated.post.id);
    if (index == -1) return;
    if (updated.isNsfw) {
      _posts.removeAt(index);
      _seenIds.remove(updated.post.id);
    } else {
      _posts[index] = updated;
    }
    notifySafely();
  }

  Future<void> vote(PostView post, int direction) async {
    if (!_session.isAuthenticated) {
      throw const ApiException('Sign in to vote on posts.');
    }
    final current = _posts.firstWhere(
      (item) => item.post.id == post.post.id,
      orElse: () => post,
    );
    final newVote = current.myVote == direction ? 0 : direction;
    final delta = newVote - current.myVote;
    final optimistic = current.copyWith(
      myVote: newVote,
      counts: current.counts.copyWith(score: current.counts.score + delta),
    );
    replacePost(optimistic);
    try {
      final updated = await _repository.votePost(current.post.id, newVote);
      replacePost(updated);
    } on Object {
      replacePost(current);
      rethrow;
    }
  }

  Future<void> toggleSave(PostView post) async {
    if (!_session.isAuthenticated) {
      throw const ApiException('Sign in to save posts.');
    }
    final current = _posts.firstWhere(
      (item) => item.post.id == post.post.id,
      orElse: () => post,
    );
    final target = !current.saved;
    replacePost(current.copyWith(saved: target));
    try {
      final updated = await _repository.savePost(current.post.id, target);
      replacePost(updated);
    } on Object {
      replacePost(current);
      rethrow;
    }
  }

  List<PostView> _deduplicate(List<PostView> input) {
    final seen = <int>{};
    final output = <PostView>[];
    for (final post in input) {
      if (seen.add(post.post.id)) output.add(post);
    }
    return output;
  }
}
