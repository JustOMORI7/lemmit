import '../../core/utils/json.dart';
import 'enums.dart';

class Community {
  const Community({
    required this.id,
    required this.name,
    required this.title,
    this.description,
    this.rules,
    this.icon,
    this.banner,
    this.isNsfw = false,
    this.actorId = '',
    this.isLocal = false,
    this.postingRestrictedToMods = false,
  });

  final int id;
  final String name;
  final String title;
  final String? description;
  final String? rules;
  final String? icon;
  final String? banner;
  final bool isNsfw;
  final String actorId;
  final bool isLocal;
  final bool postingRestrictedToMods;

  String get handle => 'c/$name';

  String get instanceLabel {
    final uri = Uri.tryParse(actorId);
    return uri?.host ?? '';
  }

  factory Community.fromJson(JsonMap json) {
    return Community(
      id: jsonInt(json['id']),
      name: jsonStringOr(json['name'], 'unknown'),
      title: jsonStringOr(json['title'], jsonStringOr(json['name'], 'unknown')),
      description: _nonEmpty(jsonString(json['description'])),
      rules: _nonEmpty(jsonString(json['rules'])),
      icon: _nonEmpty(jsonString(json['icon'])),
      banner: _nonEmpty(jsonString(json['banner'])),
      isNsfw: jsonBool(json['nsfw']),
      actorId: jsonStringOr(json['actor_id'], ''),
      isLocal: jsonBool(json['local']),
      postingRestrictedToMods: jsonBool(json['posting_restricted_to_mods']),
    );
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }
}

class CommunityCounts {
  const CommunityCounts({
    this.subscribers = 0,
    this.posts = 0,
    this.comments = 0,
    this.usersActiveDay = 0,
    this.usersActiveWeek = 0,
    this.usersActiveMonth = 0,
  });

  final int subscribers;
  final int posts;
  final int comments;
  final int usersActiveDay;
  final int usersActiveWeek;
  final int usersActiveMonth;

  factory CommunityCounts.fromJson(JsonMap json) {
    return CommunityCounts(
      subscribers: jsonInt(json['subscribers']),
      posts: jsonInt(json['posts']),
      comments: jsonInt(json['comments']),
      usersActiveDay: jsonInt(json['users_active_day']),
      usersActiveWeek: jsonInt(json['users_active_week']),
      usersActiveMonth: jsonInt(json['users_active_month']),
    );
  }
}

class CommunityView {
  const CommunityView({
    required this.community,
    required this.counts,
    this.subscription = SubscriptionState.notSubscribed,
    this.blocked = false,
  });

  final Community community;
  final CommunityCounts counts;
  final SubscriptionState subscription;
  final bool blocked;

  bool get isSubscribed => subscription == SubscriptionState.subscribed;

  CommunityView copyWith({
    Community? community,
    CommunityCounts? counts,
    SubscriptionState? subscription,
    bool? blocked,
  }) {
    return CommunityView(
      community: community ?? this.community,
      counts: counts ?? this.counts,
      subscription: subscription ?? this.subscription,
      blocked: blocked ?? this.blocked,
    );
  }

  factory CommunityView.fromJson(JsonMap json) {
    return CommunityView(
      community: Community.fromJson(jsonMap(json['community'])),
      counts: CommunityCounts.fromJson(jsonMap(json['counts'])),
      subscription: SubscriptionState.fromApi(json['subscribed']),
      blocked: jsonBool(json['blocked']),
    );
  }
}
