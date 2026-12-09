# lemmit

A native, privacy-respecting Lemmy client for Android, built with Flutter and
the real Lemmy v3 HTTP API. The interface is dark-only and tuned to the supplied
`home.svg`, `post.svg` and `comments.svg` references.

## Features

- **Customization**: six full themes (Ember, Midnight, AMOLED, Forest, Rosé and
  a light Paper theme), eight accent colors, text scaling, compact cards,
  default feed/sort choices, haptics and remembered tabs.
- **Content controls**: sensitive content can be hidden, blurred behind a
  tap-to-reveal overlay, or shown. Feed images can load always, on Wi-Fi only,
  in Data saver mode (small thumbnails, capped decode size), or never.
  Feeds load the full-resolution original image, not Lemmy's small proxy.
  The "blur media" option blurs quietly (no sensitive warning) since it is
  something you chose yourself. Downloads save to the public gallery
  (Pictures/<folder>, Movies/<folder> for videos), configurable in Settings.
  Markdown images can optionally render inline. Post images can use uniform
  cropped height or their natural height (Settings → Content). Long-pressing
  any post image opens the full-screen viewer (pinch/double-tap zoom,
  tap to hide chrome, download to Pictures/lemmit, copy link).
- **Swipe gestures**: swipe posts for upvote/save (configurable per direction),
  comments for reply/save, and community rows for join/favorite.
- **Home feed** with All / Local / Subscribed listings, sort selection, pull to
  refresh and cursor-based infinite scrolling (page-number fallback for older
  instances).
- **Discover** with popular-community browsing, debounced search across posts,
  comments, communities and users, and paginated results.
- **Post detail** with vote/save actions, markdown rendering, cached images,
  threaded comments with pagination ("load more"), sorting, tap-to-collapse
  on any comment, and inline replies. Comment actions use larger tap targets.
  NSFW posts show an "NSFW" badge next to the title.
- **Create** posts with community picking, optional URL or markdown body.
- **Chat** built on Lemmy private messages, grouped into conversations with
  read state and sending.
- **Inbox** with replies and mentions, unread badges and mark-as-read.
- **Drawer communities**: communities you follow and locally favorited
  communities are listed in the hamburger menu, with instant cached rendering.
  The account card opens your profile ("View profile").
- **Notifications**: optional UnifiedPush registration (bring your own
  distributor/gateway) plus local background polling (15–60 min) for replies,
  mentions and private messages, with per-category toggles and a test
  notification. Tapping a notification opens the matching tab.
- **Profile and settings**: session view, saved posts, instance switching,
  sign out, cache controls, settings reset and privacy information.
- **Onboarding** with recommended instances or any custom HTTPS instance, then
  anonymous browsing or sign-in.
- Loading, empty, error and offline states throughout, plus badge counts,
  back-button handling and lifecycle refresh.

## Privacy and security

- Only HTTPS instances are accepted; hostnames, credentials, paths and queries
  are validated.
- Session JWTs live in Android Keystore-backed secure storage
  (`flutter_secure_storage`). Passwords are used only for the login request and
  are never persisted.
- No analytics, telemetry or ad SDKs. No tokens, passwords or response bodies
  are logged.
- Sensitive content defaults to **hidden** and is filtered client-side
  everywhere (feeds, search, community pages, profiles, inbox). Users can
  optionally blur or show it in Settings.
- Images embedded in federated markdown render as tap-to-open placeholders by
  default, preventing tracking pixels. Inline loading is opt-in.
- Releases are signed with a local release keystore (`android/key.properties`,
  git-ignored) when present; the build falls back to debug signing otherwise.

## Architecture

```
lib/
  app.dart                      App providers and root gate
  main.dart                     Entry point, edge-to-edge system UI
  core/
    api/                        HTTP transport and typed API errors
    config/                     Recommended instances
    content/                    Sensitive-content policy
    settings/                   Persisted user settings
    state/                      Shared ChangeNotifier base
    storage/                    Secure token and preference stores
    theme/                      Palettes, ThemeExtension and Material 3 themes
    utils/                      URL validation, JSON, time and haptics helpers
  data/
    models/                     Typed Lemmy v3 models
    repositories/               All Lemmy endpoint calls
  features/
    auth/                       Login and auth gate
    communities/                Joined and favorite communities
    chat/                       Private-message controllers/screens
    community/                  Community screen
    create/                     Post composer
    discover/                   Browse and search
    home/                       Feed controller and screen
    inbox/                      Replies and mentions
    onboarding/                 Instance setup
    post/                       Post detail and comments
    profile/                    Profile and user pages
    saved/                      Saved posts
    settings/                   Settings and instance switching
    shell/                      Five-tab shell, drawer, session, connectivity
  widgets/                      Reusable cards, media, markdown, states
test/                           Model, URL, time and markdown widget tests
```

State management uses `provider` and `ChangeNotifier` controllers. UI widgets
never build API URLs or parse raw JSON; all HTTP calls go through
`LemmyRepository`, which in turn uses `ApiClient`.

## Dependencies

- `http` – Lemmy HTTP transport
- `provider` – state management
- `flutter_secure_storage` – session token storage
- `shared_preferences` – instance and onboarding preferences
- `cached_network_image` – image loading and caching
- `flutter_markdown` – federated markdown rendering
- `connectivity_plus` – offline banner and Wi-Fi image policy
- `flutter_cache_manager` – clears cached images from Settings
- `url_launcher` – external links
- `unifiedpush` – optional UnifiedPush distributor registration
- `flutter_local_notifications` – local notification display
- `workmanager` – background unread polling
- `material_ui` – Material 3 widgets used by this Flutter version

## Requirements

- Flutter 3.50+ with Dart 3.14+
- An Android SDK with platform 36 and build-tools 36+
- JDK 17+ (JDK 21 is recommended)
- An Android device or emulator running Android 7.0+ (minSdk 24)

## Run and build

```bash
flutter pub get
flutter analyze
flutter test
flutter run                       # on a connected Android device
flutter build apk --debug
flutter build apk --release
```

Outputs:

- `build/app/outputs/flutter-apk/app-debug.apk`
- `build/app/outputs/flutter-apk/app-release.apk`

The release build currently uses the template's debug signing configuration so
it installs and runs. Configure a private keystore before distributing the app.

## API

The client targets the Lemmy v3 API (`/api/v3/...`). It supports Lemmy
0.19.x-style cursor pagination and falls back to page numbers when an instance
does not return `next_page`.

## Limitations

- Comment threads paginate 50 at a time with an explicit "load more" action.
- Federated search and feeds are limited to the connected instance's API.
- Push needs a UnifiedPush distributor installed on the device; Lemmy itself
  has no push API, so without an optional self-hosted gateway the app falls
  back to periodic background polling (Android minimum 15 minutes). A local
  release keystore is used for this build.
