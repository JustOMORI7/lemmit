# lemmit

A native, privacy-respecting Lemmy client for Android, built with Flutter and
the real Lemmy v3 HTTP API. The interface is dark-only and tuned to the supplied
`home.svg`, `post.svg` and `comments.svg` references.

## Features

- **Home feed** with All / Local / Subscribed listings, sort selection, pull to
  refresh and cursor-based infinite scrolling (page-number fallback for older
  instances).
- **Discover** with popular-community browsing, debounced search across posts,
  comments, communities and users, and paginated results.
- **Post detail** with vote/save actions, markdown rendering, cached images,
  threaded comments, sorting, collapsing and inline replies.
- **Create** posts with community picking, optional URL or markdown body.
- **Chat** built on Lemmy private messages, grouped into conversations with
  read state and sending.
- **Inbox** with replies and mentions, unread badges and mark-as-read.
- **Profile and settings**: session view, saved posts, instance switching,
  sign out and privacy information.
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
- NSFW posts and communities are filtered client-side everywhere, including
  feeds, comments, search, community pages, profiles and inbox. There is no
  NSFW bypass control.
- Images embedded in federated markdown are rendered as tappable placeholders
  instead of loading automatically, preventing tracking pixels.

## Architecture

```
lib/
  app.dart                      App providers and root gate
  main.dart                     Entry point, edge-to-edge system UI
  core/
    api/                        HTTP transport and typed API errors
    config/                     Recommended instances
    state/                      Shared ChangeNotifier base
    storage/                    Secure token and preference stores
    theme/                      Colors and Material 3 dark theme
    utils/                      URL validation, JSON and time helpers
  data/
    models/                     Typed Lemmy v3 models
    repositories/               All Lemmy endpoint calls
  features/
    auth/                       Login and auth gate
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
- `connectivity_plus` – offline banner
- `url_launcher` – external links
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

- Automated verification here covered formatting, static analysis, unit/widget
  tests and APK builds. The app was **not** run on a physical Android device or
  emulator in this environment.
- Comment threads fetch the first 80 comments; deeper paging is not implemented.
- Federated search and feeds are limited to the connected instance's API.
- No push notifications; unread badges refresh on launch, sign-in, app resume
  and explicit refresh.
- The release APK is debug-signed until a distribution keystore is configured.
- NSFW content is always hidden and cannot be enabled.
