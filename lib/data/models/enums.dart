/// Values sent to the Lemmy v3 API. Keeping these in one place avoids
/// scattering stringly-typed constants throughout the UI.
enum PostListingType {
  all('All', 'Home'),
  local('Local', 'Local'),
  subscribed('Subscribed', 'Subscribed');

  const PostListingType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum PostSortType {
  active('Active', 'Active'),
  hot('Hot', 'Hot'),
  newest('New', 'New'),
  old('Old', 'Old'),
  scaled('Scaled', 'Scaled'),
  controversial('Controversial', 'Controversial'),
  topDay('TopDay', 'Top today'),
  topWeek('TopWeek', 'Top this week'),
  topMonth('TopMonth', 'Top this month'),
  topYear('TopYear', 'Top this year'),
  topAll('TopAll', 'Top all time'),
  mostComments('MostComments', 'Most comments'),
  newComments('NewComments', 'New comments');

  const PostSortType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum CommentSortType {
  hot('Hot', 'Best'),
  top('Top', 'Top'),
  newest('New', 'New'),
  old('Old', 'Old'),
  controversial('Controversial', 'Controversial');

  const CommentSortType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

enum SearchType {
  all('All'),
  comments('Comments'),
  posts('Posts'),
  communities('Communities'),
  users('Users');

  const SearchType(this.apiValue);

  final String apiValue;
}

enum SearchSortType {
  topAll('TopAll'),
  topDay('TopDay'),
  topWeek('TopWeek'),
  topMonth('TopMonth'),
  topYear('TopYear'),
  new_('New');

  const SearchSortType(this.apiValue);

  final String apiValue;
}

enum SubscriptionState {
  subscribed,
  notSubscribed,
  pending;

  static SubscriptionState fromApi(Object? value) {
    return switch (value) {
      'Subscribed' || 'subscribed' => SubscriptionState.subscribed,
      'Pending' || 'pending' => SubscriptionState.pending,
      _ => SubscriptionState.notSubscribed,
    };
  }

  String get apiValue => switch (this) {
        SubscriptionState.subscribed => 'Subscribed',
        SubscriptionState.notSubscribed => 'NotSubscribed',
        SubscriptionState.pending => 'Pending',
      };
}
