import '../../core/utils/json.dart';
import 'person.dart';

class SiteInfo {
  const SiteInfo({
    required this.id,
    required this.name,
    this.description,
    this.version = '',
    this.isPrivate = false,
    this.enableDownvotes = true,
    this.enableNsfw = true,
    this.registrationMode,
    this.counts = const SiteCounts(),
  });

  final int id;
  final String name;
  final String? description;
  final String version;
  final bool isPrivate;
  final bool enableDownvotes;
  final bool enableNsfw;
  final String? registrationMode;
  final SiteCounts counts;

  factory SiteInfo.fromJson(JsonMap json) {
    final siteView = jsonMap(json['site_view']);
    final site = jsonMap(siteView['site']);
    final localSite = jsonMap(siteView['local_site']);
    return SiteInfo(
      id: jsonInt(site['id']),
      name: jsonStringOr(site['name'], 'Lemmy'),
      description: jsonString(site['description']),
      version: jsonStringOr(json['version'], ''),
      isPrivate: jsonBool(localSite['private_instance']),
      enableDownvotes: jsonBool(localSite['enable_downvotes'], true),
      enableNsfw: jsonBool(localSite['enable_nsfw'], true),
      registrationMode: jsonString(localSite['registration_mode']),
      counts: SiteCounts.fromJson(jsonMap(siteView['counts'])),
    );
  }
}

class SiteCounts {
  const SiteCounts({
    this.users = 0,
    this.posts = 0,
    this.comments = 0,
    this.communities = 0,
    this.usersActiveMonth = 0,
  });

  final int users;
  final int posts;
  final int comments;
  final int communities;
  final int usersActiveMonth;

  factory SiteCounts.fromJson(JsonMap json) {
    return SiteCounts(
      users: jsonInt(json['users']),
      posts: jsonInt(json[l.postsCountLabel]),
      comments: jsonInt(json[l.commentCountLabel]),
      communities: jsonInt(json['communities']),
      usersActiveMonth: jsonInt(json['users_active_month']),
    );
  }
}

class MyUser {
  const MyUser({
    required this.personView,
    this.isAdmin = false,
  });

  final PersonView personView;
  final bool isAdmin;

  Person get person => personView.person;

  factory MyUser.fromJson(JsonMap json) {
    final localUserView = jsonMap(json['local_user_view']);
    final localUser = jsonMap(localUserView['local_user']);
    final person = jsonMap(localUserView['person']);
    var counts = jsonMap(localUserView['counts']);
    if (counts.isEmpty) {
      // Newer instances may nest counts under person_view instead.
      counts = jsonMap(jsonMap(json['person_view'])['counts']);
    }
    final isAdmin = jsonBool(localUser['admin']) ||
        jsonBool(localUserView['is_admin']) ||
        jsonBool(json['is_admin']);
    return MyUser(
      personView: PersonView(
        person: Person.fromJson(person),
        counts: PersonCounts.fromJson(counts),
        isAdmin: isAdmin,
      ),
      isAdmin: isAdmin,
    );
  }
}

class SiteResponse {
  const SiteResponse({required this.site, this.myUser, this.version = ''});

  final SiteInfo site;
  final MyUser? myUser;
  final String version;

  factory SiteResponse.fromJson(JsonMap json) {
    final site = SiteInfo.fromJson(json);
    final myUserJson = json['my_user'];
    return SiteResponse(
      site: site,
      version: site.version,
      myUser: myUserJson is Map ? MyUser.fromJson(jsonMap(myUserJson)) : null,
    );
  }
}

class LoginResponse {
  const LoginResponse({
    required this.jwt,
    this.registrationCreated = false,
    this.verifyEmailSent = false,
  });

  final String jwt;
  final bool registrationCreated;
  final bool verifyEmailSent;

  factory LoginResponse.fromJson(JsonMap json) {
    return LoginResponse(
      jwt: jsonStringOr(json['jwt'], ''),
      registrationCreated: jsonBool(json['registration_created']),
      verifyEmailSent: jsonBool(json['verify_email_sent']),
    );
  }
}

class UnreadCount {
  const UnreadCount({
    this.replies = 0,
    this.mentions = 0,
    this.privateMessages = 0,
  });

  final int replies;
  final int mentions;
  final int privateMessages;

  int get inboxTotal => replies + mentions;

  factory UnreadCount.fromJson(JsonMap json) {
    return UnreadCount(
      replies: jsonInt(json['replies']),
      mentions: jsonInt(json['mentions']),
      privateMessages: jsonInt(json['private_messages']),
    );
  }
}
