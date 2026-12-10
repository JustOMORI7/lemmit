/// Values sent to the Lemmy v3 API. Keeping these in one place avoids
/// scattering stringly-typed constants throughout the UI.
enum PostListingType {
  all(l.searchAll, l.home),
  local(l.listingLocal, l.listingLocal),
  subscribed(l.listingSubscribed, l.listingSubscribed);

  const PostListingType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum PostSortType {
  active(l.sortActive, l.sortActive),
  hot(l.sortHot, l.sortHot),
  newest(l.sortNew, l.sortNew),
  topDay('TopDay', l.sortTopDay),
  topWeek('TopWeek', l.sortTopWeek),
  topMonth('TopMonth', l.sortTopMonth),
  topYear('TopYear', l.sortTopYear),
  topAll('TopAll', l.sortTopAll),
  mostComments('MostComments', l.sortMostComments),
  newComments('NewComments', l.sortNewComments);

  const PostSortType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum CommentSortType {
  hot(l.sortHot, l.commentSortBest),
  top(l.sortTop, l.sortTop),
  newest(l.sortNew, l.sortNew),
  old(l.sortOld, l.sortOld),
  controversial(l.sortControversial, l.sortControversial);

  const CommentSortType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum SearchType {
  all(l.searchAll),
  comments(l.commentsHeader),
  posts(l.searchPosts),
  communities(l.searchCommunities),
  users(l.searchUsers);

  const SearchType(this.apiValue);

  final String apiValue;
}

enum SearchSortType {
  topAll('TopAll'),
  topDay('TopDay'),
  topWeek('TopWeek'),
  topMonth('TopMonth'),
  topYear('TopYear'),
  new_(l.sortNew);

  const SearchSortType(this.apiValue);

  final String apiValue;
}

enum SubscriptionState {
  subscribed,
  notSubscribed,
  pending;

  static SubscriptionState fromApi(Object? value) {
    return switch (value) {
      l.listingSubscribed || 'subscribed' => SubscriptionState.subscribed,
      l.pendingAction || 'pending' => SubscriptionState.pending,
      _ => SubscriptionState.notSubscribed,
    };
  }

  String get apiValue => switch (this) {
        SubscriptionState.subscribed => l.listingSubscribed,
        SubscriptionState.notSubscribed => 'NotSubscribed',
        SubscriptionState.pending => l.pendingAction,
      };
}
